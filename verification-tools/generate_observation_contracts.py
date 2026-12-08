#!/usr/bin/env python3
"""Generate offline wire/JSON contracts using pinned descriptor sets and Python protobuf."""
import argparse
import base64
import collections
import re
import subprocess
from pathlib import Path

from google.protobuf import descriptor_pb2, descriptor_pool, json_format, message_factory
from google.protobuf.descriptor import FieldDescriptor as F

PINS = {
    "v4": "2d66477678d877ee5ff51c9e1eeab518a96dcd94",
    "legacy": "17d707685a8cbe5e0b6c930850b5a2c75b85bbd8",
}
WRAPPERS = dict(zip(
    ("info", "component_information", "component_information_server", "log_files", "param",
     "telemetry", "telemetry_server", "camera", "ftp", "transponder"),
    ("Info", "ComponentInformation", "ComponentInformationServer", "LogFiles", "Param",
     "Telemetry", "TelemetryServer", "Camera", "Ftp", "Transponder"),
))
# These compatibility projections intentionally omit fields of the wire model.
# Keep them tested at the byte level but do not claim a lossless model round-trip.
LOSSY_MODELS = set()
PASSIVE_TYPES = {
    "action": "ActionResult GetTakeoffAltitudeRequest GetTakeoffAltitudeResponse GetMaximumSpeedRequest GetMaximumSpeedResponse GetReturnToLaunchAltitudeRequest GetReturnToLaunchAltitudeResponse",
    "action_server": "AllowableFlightModes GetAllowableFlightModesRequest GetAllowableFlightModesResponse ActionServerResult",
    "calibration": "CalibrationResult ProgressData CalibrateGyroResponse CalibrateAccelerometerResponse CalibrateMagnetometerResponse CalibrateLevelHorizonResponse CalibrateGimbalAccelerometerResponse",
    "follow_me": "FollowMeResult IsActiveRequest IsActiveResponse",
    "geofence": "Point Polygon GeofenceResult",
    "gimbal": "ControlStatus ControlResponse SubscribeControlRequest SetModeRequest TakeControlRequest ReleaseControlRequest SetPitchAndYawRequest SetPitchRateAndYawRateRequest GimbalResult",
    "manual_control": "ManualControlResult",
    "mission": "MissionItem MissionPlan MissionProgress MissionResult ProgressData ProgressDataOrMission IsMissionFinishedRequest IsMissionFinishedResponse SubscribeMissionProgressRequest MissionProgressResponse",
    "mission_raw": "MissionItem MissionImportData MissionProgress MissionRawResult SubscribeMissionProgressRequest MissionProgressResponse SubscribeMissionChangedRequest MissionChangedResponse",
    "mission_raw_server": "MissionItem MissionPlan MissionProgress MissionRawServerResult",
    "mocap": "PositionBody AngleBody SpeedBody AngularVelocityBody Covariance Quaternion VisionPositionEstimate AttitudePositionMocap Odometry MocapResult",
    "offboard": "PositionNedYaw PositionGlobalYaw VelocityBodyYawspeed VelocityNedYaw OffboardResult IsActiveRequest IsActiveResponse",
    "rtk": "RtcmData RtkResult",
    "server_utility": "SendStatusTextRequest SendStatusTextResponse ServerUtilityResult",
    "tune": "TuneDescription TuneResult PlayTuneRequest PlayTuneResponse",
}
ALL = ("info", "core", "component_metadata", "component_information",
       "component_information_server", "log_files", "log_streaming", "param",
       "telemetry", "telemetry_server", "camera", "ftp", "transponder", *PASSIVE_TYPES)
EXCLUDE = re.compile(r"Actuator|Reboot|Shell|Kill|Terminate|Shutdown|TargetLocation|RoiLocation|Inject")
# The allowlist limits this corpus to offline information, diagnostics, and data codecs.
# Message names may describe a transport request, but no client, native bridge,
# networking, real timestamps/locations, or device operation is used here.

def descriptors(protoc, root, pin):
    def git(*args):
        return subprocess.check_output(["git", "-C", str(root), *args]).decode().strip()
    if git("rev-parse", "HEAD") != pin or git("status", "--porcelain", "--", "."):
        raise ValueError(f"Unexpected schema revision or local modifications: {root}")
    paths = [str(root / n / f"{n}.proto") for n in ALL
             if (root / n / f"{n}.proto").is_file()]
    raw = subprocess.check_output([str(protoc), "-I", str(root), "--include_imports",
                                   "--descriptor_set_out=/dev/stdout", *paths])
    pool = descriptor_pool.DescriptorPool()
    for d in descriptor_pb2.FileDescriptorSet.FromString(raw).file:
        pool.Add(d)
    return pool

def fixture(desc, seed=0, trail=()):
    if desc.full_name in trail:
        raise ValueError(f"Recursive field requires a reviewed example: {desc.full_name}")
    msg = message_factory.GetMessageClass(desc)()
    for f in desc.fields:
        n = f.number + seed
        if f.message_type is not None:
            if f.message_type.GetOptions().map_entry:
                raise ValueError(f"Map field requires an independent fixture: {f.full_name}")
            value = fixture(f.message_type, n, trail + (desc.full_name,))
        elif f.enum_type is not None:
            values = [v.number for v in f.enum_type.values if v.number != 0]
            value = values[n % len(values)] if values else 0
        elif f.name == "command" and desc.name == "MissionItem":
            value = 65536 if f.type in (F.TYPE_UINT32, F.TYPE_UINT64) else -1
        elif f.type == F.TYPE_STRING:
            value = f"fixture-{n}-é"
        elif f.type == F.TYPE_BYTES:
            value = bytes([0, n % 256, 255])
        elif f.type == F.TYPE_BOOL:
            value = True
        elif f.type in (F.TYPE_FLOAT, F.TYPE_DOUBLE):
            value = n + 0.25
        elif f.type in (F.TYPE_UINT64, F.TYPE_FIXED64):
            value = 2**54 + n
        elif f.type in (F.TYPE_INT64, F.TYPE_SINT64, F.TYPE_SFIXED64):
            value = -2**54 - n
        elif f.type in (F.TYPE_UINT32, F.TYPE_FIXED32):
            value = 2**31 + n
        else:
            value = -n
        if f.is_repeated:
            container = getattr(msg, f.name)
            if f.message_type:
                container.add().CopyFrom(value)
                container.add().CopyFrom(fixture(f.message_type, n + 1, trail + (desc.full_name,)))
            else:
                container.extend([value, value])
        elif f.message_type:
            getattr(msg, f.name).CopyFrom(value)
        else:
            setattr(msg, f.name, value)
    return msg

def b64(value):
    return base64.b64encode(value).decode()

def find(pool, method, name):
    try:
        return getattr(pool, method)(name)
    except KeyError:
        return None

def fields(body):
    return {int(n): name for n, name in
            re.findall(r'(\d+): \.(?:same|standard|unique)\(proto: "([^"]+)"', body)}

def allowed(domain, name):
    if EXCLUDE.search(name):
        return False
    # Response envelopes are inert; only explicitly listed request/data types
    # enter this codec corpus. No hardware commands are called.
    if domain in {"action", "action_server", "mission", "mission_raw", "mission_raw_server",
                  "offboard", "mocap", "gimbal", "geofence", "manual_control", "calibration", "rtk"}:
        if name.endswith("Response"):
            return True
    if domain in PASSIVE_TYPES:
        return name.split(".")[0] in PASSIVE_TYPES[domain].split()
    return True

for domain in PASSIVE_TYPES:
    WRAPPERS[domain] = "".join(part.capitalize() for part in domain.split("_"))


HEADER = """// Generated by generate_observation_contracts.py. Offline serialization only.
import Foundation
import SwiftProtobuf
import XCTest
@testable import Mavsdk

final class ObservationSchemaContractTests: XCTestCase {
    private func verify<T: SwiftProtobuf.Message & Equatable>(
        _ type: T.Type, _ version: String, wire: String, json: String,
        omissions: [String], file: StaticString = #filePath, line: UInt = #line
    ) throws {
        let context = "\\(T.protoMessageName) (\\(version))"
        let bytes = try XCTUnwrap(Data(base64Encoded: wire), file: file, line: line)
        let value = try T(serializedData: bytes)
        let fromJSON = try T(jsonUTF8Data: Data(json.utf8))
        XCTAssertEqual(value, fromJSON, context, file: file, line: line)
        XCTAssertEqual(try value.serializedData(), bytes, context, file: file, line: line)
        let actualJSON = try JSONSerialization.jsonObject(with: value.jsonUTF8Data()) as? NSDictionary
        let expectedJSON = try JSONSerialization.jsonObject(with: Data(json.utf8)) as? NSDictionary
        XCTAssertNotNil(actualJSON, context, file: file, line: line)
        XCTAssertEqual(actualJSON, expectedJSON, context, file: file, line: line)
        XCTAssertEqual(try T(serializedData: Data()), T(), context, file: file, line: line)
        for omission in omissions {
            let bytes = try XCTUnwrap(Data(base64Encoded: omission), file: file, line: line)
            let variant = try T(serializedData: bytes)
            XCTAssertNotEqual(value, variant, context, file: file, line: line)
            XCTAssertEqual(try variant.serializedData(), bytes, context, file: file, line: line)
        }
        // Reserved in these fixtures: field 50,000, varint value 7.
        let augmented = bytes + Data([0x80, 0xb5, 0x18, 0x07])
        let future = try T(serializedData: augmented)
        XCTAssertNotEqual(future, value, context, file: file, line: line)
        XCTAssertEqual(try future.serializedData(), augmented, context, file: file, line: line)
    }

    private func verifyModel<T: SwiftProtobuf.Message & Equatable, M: Equatable>(
        _ type: T.Type, wire: String, omissions: [String],
        project: (T) -> M, encode: (M) -> T,
        file: StaticString = #filePath, line: UInt = #line
    ) throws {
        let bytes = try XCTUnwrap(Data(base64Encoded: wire), file: file, line: line)
        let value = try T(serializedData: bytes)
        let model = project(value)
        XCTAssertEqual(model, project(value), T.protoMessageName, file: file, line: line)
        XCTAssertEqual(try encode(model).serializedData(), bytes, T.protoMessageName, file: file, line: line)
        for omission in omissions {
            let bytes = try XCTUnwrap(Data(base64Encoded: omission), file: file, line: line)
            let variant = project(try T(serializedData: bytes))
            XCTAssertNotEqual(model, variant, T.protoMessageName, file: file, line: line)
        }
    }

    private func verifyProjectedEnum<T: SwiftProtobuf.Enum & CaseIterable & Equatable>(
        _ type: T.Type, roundTrip: (T) -> T,
        file: StaticString = #filePath, line: UInt = #line
    ) throws {
        for value in T.allCases {
            XCTAssertEqual(roundTrip(value), value, file: file, line: line)
        }
        let future = try XCTUnwrap(T(rawValue: 32_767), file: file, line: line)
        XCTAssertEqual(roundTrip(future), future, file: file, line: line)
    }

    private func verifyEnum<T: SwiftProtobuf.Enum & CaseIterable & Equatable>(
        _ type: T.Type, _ values: [Int], file: StaticString = #filePath, line: UInt = #line
    ) throws {
        XCTAssertEqual(Array(T.allCases).map(\\.rawValue), values, file: file, line: line)
        XCTAssertEqual(T().rawValue, values.first, file: file, line: line)
        for value in values {
            let decoded = try XCTUnwrap(T(rawValue: value), file: file, line: line)
            XCTAssertEqual(decoded.rawValue, value, file: file, line: line)
        }
        let unknown = try XCTUnwrap(T(rawValue: 32_767), file: file, line: line)
        XCTAssertEqual(unknown.rawValue, 32_767, file: file, line: line)
        XCTAssertFalse(T.allCases.contains(unknown), file: file, line: line)
    }
"""

def main():
    arg = argparse.ArgumentParser(description=__doc__)
    for n in ("protoc", "v4", "legacy", "swift", "output"):
        arg.add_argument("--" + n, type=Path, required=True)
    args = arg.parse_args()
    pools = {v: descriptors(args.protoc.resolve(), getattr(args, v).resolve(), pin)
             for v, pin in PINS.items()}
    blocks = []
    schema_fallbacks = collections.Counter()
    origins = collections.Counter()
    enum_origins = collections.Counter()
    projections = 0
    missing = []
    for domain in ALL:
        path = args.swift / f"{domain}.pb.swift"
        if not path.exists():
            continue
        gen = path.read_text()
        wrapper = WRAPPERS.get(domain)
        models = {}
        if wrapper:
            wrapper_source = (args.swift / f"{wrapper}.swift").read_text()
            parents = {}
            for line in wrapper_source.splitlines():
                decl = re.match(r"^( +)public (?:struct|enum) (\w+): Equatable \{", line)
                if decl:
                    indent, name = decl.groups()
                    level = len(indent)
                    parents = {i: n for i, n in parents.items() if i < level}
                    parents[level] = name
                bridge = re.match(r"^( +)internal var (rpc\w+): (Mavsdk_Rpc_[\w.]+) \{", line)
                if bridge:
                    indent, key, rpc = bridge.groups()
                    model_path = [n for i, n in sorted(parents.items()) if i < len(indent)]
                    if model_path and rpc not in LOSSY_MODELS:
                        models[rpc] = (".".join([wrapper, *model_path]), key)
        messages = re.findall(
                r'^extension (\w+): SwiftProtobuf\.Message[^\n]* \{\n'
                r'\s*static let protoMessageName[^\n]* \+ "\.([\w.]+)"\n(.*?)^\}',
                gen, flags=re.M | re.S)
        names = {f"mavsdk.rpc.{domain}.{name}": fields(body) for _, name, body in messages}
        def compatible(desc, seen=frozenset()):
            if desc.full_name in seen:
                return True
            if {f.number: f.name for f in desc.fields} != names.get(desc.full_name):
                return False
            return all(f.message_type is None or compatible(f.message_type, seen | {desc.full_name})
                       for f in desc.fields)
        for ty, name, body in messages:
            if not allowed(domain, name):
                continue
            full_name = f"mavsdk.rpc.{domain}.{name}"
            choice = None
            for version, pool in pools.items():
                desc = find(pool, "FindMessageTypeByName", full_name)
                if desc is not None and compatible(desc):
                    choice = (version, desc)
                    break
            if choice is None:
                missing.append(full_name)
                continue
            version, desc = choice
            msg = fixture(desc)
            packed = b64(msg.SerializeToString(deterministic=True))
            json = json_format.MessageToJson(msg, indent=None, ensure_ascii=False, sort_keys=True)
            if '"#' in json:
                raise ValueError(f"Fixture delimiter: {full_name}")
            omissions = []
            for f, _ in msg.ListFields():
                variant = message_factory.GetMessageClass(desc)()
                variant.CopyFrom(msg)
                variant.ClearField(f.name)
                omissions.append(f'"{b64(variant.SerializeToString(deterministic=True))}"')
            blocks.append(f'''    func test{ty.removeprefix("Mavsdk_Rpc_").replace("_", "")}() throws {{
        try verify({ty}.self, "{version}", wire: "{packed}", json: #"{json}"#,
                   omissions: [{", ".join(omissions)}])
    }}''')
            if ty in models:
                model, key = models[ty]
                blocks.append(f'''    func testModel{ty.removeprefix("Mavsdk_Rpc_").replace("_", "")}() throws {{
        try verifyModel({ty}.self, wire: "{packed}", omissions: [{", ".join(omissions)}],
                        project: {model}.translateFromRpc, encode: {{ $0.{key} }})
    }}''')
                projections += 1
            origins[version] += 1
            if version == "legacy":
                schema_fallbacks[domain] += 1
        prefix = re.search(r'private let _protobuf_package = "([^"]+)"', gen)
        prefix = prefix.group(1) if prefix else f"mavsdk.rpc.{domain}"
        swift_prefix = "Mavsdk_Rpc_" + "".join(w.capitalize() for w in domain.split("_")) + "_"
        for ty, body in re.findall(
                r"^extension ([\w.]+): SwiftProtobuf\._ProtoNameProviding \{\n(.*?)^\}",
                gen, flags=re.M | re.S):
            if not ty.startswith(swift_prefix) or not allowed(domain, ty[len(swift_prefix):]):
                continue
            name = ty.removeprefix(swift_prefix)
            known_values = fields(body)
            for version, pool in pools.items():
                desc = find(pool, "FindEnumTypeByName", f"{prefix}.{name}")
                if desc is None or {v.number: v.name for v in desc.values} != known_values:
                    continue
                method = ty.removeprefix("Mavsdk_Rpc_").replace("_", "").replace(".", "")
                numeric = ", ".join(str(k) for k in dict.fromkeys(v.number for v in desc.values))
                blocks.append(f"    func testEnum{method}() throws {{ try verifyEnum({ty}.self, [{numeric}]) }}")
                if ty in models:
                    model, key = models[ty]
                    blocks.append(f"    func testModelEnum{method}() throws {{ try verifyProjectedEnum({ty}.self) {{ {model}.translateFromRpc($0).{key} }} }}")
                    projections += 1
                enum_origins[version] += 1
                break
            else:
                missing.append(f"{prefix}.{name} enum")
    args.output.write_text(HEADER + "\n".join(blocks) + "\n}\n")
    print(f"Generated {dict(origins)}; enum cases by schema: {dict(enum_origins)}; {projections} model projections; legacy by module: {dict(schema_fallbacks)}; unmatched: {missing}")

if __name__ == "__main__":
    main()
