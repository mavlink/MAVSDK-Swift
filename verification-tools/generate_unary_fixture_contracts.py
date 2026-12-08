#!/usr/bin/env python3
"""Generate local-only unary adapter contract tests from reviewed cases."""
import re
import sys
from pathlib import Path

# Each case specifies the public invocation and independent expected request
# assignments; synthetic replies are never transferred to a native service.
CASES = [
    ("action_server", "GetAllowableFlightModes", "", "flightModes.canAutoMode = true", "true", "", ".map(\\.canAutoMode)"),
    ("ftp", "GetOurCompid", "", "compid = 37", "UInt32(37)"),
    ("offboard", "IsActive", "", "isActive = true", "true"),
    ("follow_me", "IsActive", "", "isActive = true", "true"),
    ("action", "GetTakeoffAltitude", "", "altitude = 12.5", "Float(12.5)"),
    ("action", "GetMaximumSpeed", "", "speed = 8.5", "Float(8.5)"),
    ("action", "GetReturnToLaunchAltitude", "", "relativeAltitudeM = 7.5", "Float(7.5)"),
    ("camera", "Prepare", "", "", True),
    ("camera", "TakePhoto", "", "", True),
    ("camera", "StartPhotoInterval", "intervalS: 1.25", "", True, "intervalS = 1.25"),
    ("camera", "StopPhotoInterval", "", "", True),
    ("camera", "StartVideo", "", "", True),
    ("camera", "StopVideo", "", "", True),
    ("camera", "StartVideoStreaming", "", "", True),
    ("camera", "StopVideoStreaming", "", "", True),
    ("camera", "SetMode", "mode: .video", "", True, "mode = .video"),
    ("camera", "SelectCamera", "cameraID: 7", "", True, "cameraID = 7"),
    ("camera", "ListPhotos", "componentID: 37, photosRange: .sinceConnection", "", "[Camera.CaptureInfo]()", "componentID = 37; request.photosRange = .sinceConnection"),
    ("camera", "GetSetting", "setting: setting", "setting.settingID = \"fixture-return\"", '"fixture-return"', "setting = setting.rpcSetting", ".map(\\.settingID)"),
    ("camera", "SetSetting", "setting: setting", "", True, "setting = setting.rpcSetting"),
    ("ftp", "AreFilesIdentical", 'localFilePath: "/fixture/a", remoteFilePath: "/fixture/b"', "areIdentical = true", "true", 'localFilePath = "/fixture/a"; request.remoteFilePath = "/fixture/b"'),
    ("ftp", "CreateDirectory", 'remoteDir: "/fixture/a"', "", True, 'remoteDir = "/fixture/a"'),
    ("ftp", "RemoveDirectory", 'remoteDir: "/fixture/empty"', "", True, 'remoteDir = "/fixture/empty"'),
    ("ftp", "RemoveFile", 'remoteFilePath: "/fixture/a"', "", True, 'remoteFilePath = "/fixture/a"'),
    ("ftp", "Rename", 'remoteFromPath: "/fixture/a", remoteToPath: "/fixture/b"', "", True, 'remoteFromPath = "/fixture/a"; request.remoteToPath = "/fixture/b"'),
    ("ftp", "SetRootDirectory", 'rootDir: "/fixture"', "", True, 'rootDir = "/fixture"'),
    ("ftp", "Reset", "", "", True),
    ("param", "SetParamInt", 'name: "fixture_counter", value: -7', "", True, 'name = "fixture_counter"; request.value = -7'),
    ("param", "SetParamFloat", 'name: "fixture_counter", value: 1.25', "", True, 'name = "fixture_counter"; request.value = 1.25'),
    ("param", "SetParamCustom", 'name: "fixture_note", value: "sample"', "", True, 'name = "fixture_note"; request.value = "sample"'),
    ("transponder", "SetRateTransponder", "rateHz: 1.25", "", True, "rateHz = 1.25"),
    ("telemetry", "GetGpsGlobalOrigin", "", "gpsGlobalOrigin.altitudeM = 2.5", "Float(2.5)", "", ".map(\\.altitudeM)"),
    ("telemetry_server", "PublishSysStatus", 'battery: .init(voltageV: 1.25, remainingPercent: 0.5), rcReceiverStatus: true, gyroStatus: false, accelStatus: true, magStatus: false, gpsStatus: true', "", True, 'battery.voltageV = 1.25; request.battery.remainingPercent = 0.5; request.rcReceiverStatus = true; request.accelStatus = true; request.gpsStatus = true'),
    ("telemetry_server", "PublishExtendedSysState", 'vtolState: .undefined, landedState: .onGround', "", True, 'vtolState = .undefined; request.landedState = .onGround'),
    ("telemetry_server", "PublishBattery", 'battery: .init(voltageV: 1.25, remainingPercent: 0.5)', "", True, 'battery.voltageV = 1.25; request.battery.remainingPercent = 0.5'),
    ("telemetry_server", "PublishStatusText", 'statusText: .init(type: .info, text: "fixture")', "", True, 'statusText.type = .info; request.statusText.text = "fixture"'),
    ("telemetry_server", "PublishUnixEpochTime", 'timeUs: UInt64.max', "", True, 'timeUs = UInt64.max'),
    ("component_information", "AccessFloatParams", "", 'params = [.with { $0.name = "fixture" }]', '["fixture"]', "", '.map { $0.map(\\.name) }'),
    ("component_information_server", "ProvideFloatParam", "param: floatParam", "", True, "param = floatParam.rpcFloatParam"),
    ("telemetry_server", "PublishHome", 'home: .init(latitudeDeg: 0, longitudeDeg: 0, absoluteAltitudeM: 0, relativeAltitudeM: 0)', "", True, 'home = .init()'),
    ("telemetry_server", "PublishPosition", 'position: .init(latitudeDeg: 0, longitudeDeg: 0, absoluteAltitudeM: 0, relativeAltitudeM: 0), velocityNed: .init(northMS: 0, eastMS: 0, downMS: 0), heading: .init(headingDeg: 1.25)', "", True, 'position = .init(); request.velocityNed = .init(); request.heading.headingDeg = 1.25'),
    ("telemetry_server", "PublishPositionVelocityNed", 'positionVelocityNed: .init(position: .init(northM: 0, eastM: 0, downM: 0), velocity: .init(northMS: 0, eastMS: 0, downMS: 0))', "", True, 'positionVelocityNed.position = .init(); request.positionVelocityNed.velocity = .init()'),
    ("telemetry_server", "PublishGroundTruth", 'groundTruth: .init(latitudeDeg: 0, longitudeDeg: 0, absoluteAltitudeM: 0)', "", True, 'groundTruth = .init()'),
    ("mission", "UploadMission", 'missionPlan: .init(missionItems: [])', "", True, 'missionPlan = .init()'),
    ("mission_raw", "UploadMission", 'missionItems: []', "", True),
    ("mission", "IsMissionFinished", "", "isFinished = true", "true"),
    ("mission", "GetReturnToLaunchAfterMission", "", "enable = true", "true"),
    ("mission", "DownloadMission", "", "missionPlan.missionItems = []", "0", "", ".map { $0.missionItems.count }"),
    ("mission_raw", "DownloadMission", "", "", "0", "", ".map { $0.count }"),
    ("calibration", "Cancel", "", "", True),
    ("gimbal", "SetPitchAndYaw", 'pitchDeg: 1.25, yawDeg: 2.5', "", True, 'pitchDeg = 1.25; request.yawDeg = 2.5'),
    ("gimbal", "SetPitchRateAndYawRate", 'pitchRateDegS: 1.25, yawRateDegS: 2.5', "", True, 'pitchRateDegS = 1.25; request.yawRateDegS = 2.5'),
    ("gimbal", "SetMode", 'gimbalMode: .yawFollow', "", True, 'gimbalMode = .yawFollow'),
    ("gimbal", "TakeControl", 'controlMode: .secondary', "", True, 'controlMode = .secondary'),
    ("gimbal", "ReleaseControl", "", "", True),
    ("mission", "CancelMissionUpload", "", "", True),
    ("mission", "CancelMissionDownload", "", "", True),
    ("mission_raw", "CancelMissionUpload", "", "", True),
    ("mission_raw", "CancelMissionDownload", "", "", True),
    ("mission_raw", "ImportQgroundcontrolMission", 'qgcPlanPath: "/fixture/empty.plan"', "", "0", 'qgcPlanPath = "/fixture/empty.plan"', '.map { $0.missionItems.count }'),
    ("telemetry_server", "PublishImu", "imu: imu", "", True, "imu.temperatureDegc = 1.25; request.imu.timestampUs = UInt64.max; request.imu.accelerationFrd = .init(); request.imu.angularVelocityFrd = .init(); request.imu.magneticFieldFrd = .init()"),
    ("telemetry_server", "PublishScaledImu", "imu: imu", "", True, "imu.temperatureDegc = 1.25; request.imu.timestampUs = UInt64.max; request.imu.accelerationFrd = .init(); request.imu.angularVelocityFrd = .init(); request.imu.magneticFieldFrd = .init()"),
    ("telemetry_server", "PublishRawImu", "imu: imu", "", True, "imu.temperatureDegc = 1.25; request.imu.timestampUs = UInt64.max; request.imu.accelerationFrd = .init(); request.imu.angularVelocityFrd = .init(); request.imu.magneticFieldFrd = .init()"),
    ("tune", "PlayTune", "tuneDescription: .init(songElements: [], tempo: 97)", "", True, "tuneDescription.tempo = 97"),
    ("server_utility", "SendStatusText", 'type: .info, text: "fixture"', "", True, 'type = .info; request.text = "fixture"'),
]
NAMES = {key: "".join(w.capitalize() for w in key.split("_")) for key, *_ in CASES}

HEADER = r'''// Generated by generate_unary_fixture_contracts.py.
// Pure loopback: one exact RPC route is permitted, with no native or hardware endpoint.
import GRPC
import NIO
import RxSwift
import RxBlocking
import SwiftProtobuf
import XCTest
@testable import Mavsdk

private enum FixtureOutcome { case accepted, rejected, unavailable }

private final class ReplyPlan {
    let method: String
    let request: Data
    let outcome: FixtureOutcome
    let success: Data
    let rejection: Data?

    init(method: String, request: Data, outcome: FixtureOutcome, success: Data, rejection: Data?) {
        self.method = method
        self.request = request
        self.outcome = outcome
        self.success = success
        self.rejection = rejection
    }

    func handle<Request: SwiftProtobuf.Message, Reply: SwiftProtobuf.Message>(
        _ method: String, request observed: Request, context: StatusOnlyCallContext
    ) -> EventLoopFuture<Reply> {
        guard method == self.method else {
            return context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
        }
        do {
            guard try observed.serializedData() == request else {
                return context.eventLoop.makeFailedFuture(GRPCStatus(code: .invalidArgument))
            }
            switch outcome {
            case .accepted: return context.eventLoop.makeSucceededFuture(try Reply(serializedData: success))
            case .rejected:
                if let rejection {
                    return context.eventLoop.makeSucceededFuture(try Reply(serializedData: rejection))
                }
                return context.eventLoop.makeFailedFuture(GRPCStatus(code: .failedPrecondition, message: "rejected by fixture"))
            case .unavailable: return context.eventLoop.makeFailedFuture(GRPCStatus(code: .unavailable))
            }
        } catch {
            return context.eventLoop.makeFailedFuture(error)
        }
    }
}

__PROVIDERS__

final class UnaryAdapterContractTests: XCTestCase {
    private func verify<Request: SwiftProtobuf.Message & Equatable, Reply: SwiftProtobuf.Message, Output: Equatable>(
        _ provider: (ReplyPlan) -> CallHandlerProvider, _ method: String, request: Request, success: Reply, rejection: Reply?,
        expected: Output, checkError: (Error) -> String?,
        invoke: (ClientConnection, MultiThreadedEventLoopGroup) -> Single<Output>,
        file: StaticString = #filePath, line: UInt = #line
    ) throws {
        let group = MultiThreadedEventLoopGroup(numberOfThreads: 2)
        defer { try? group.syncShutdownGracefully() }
        let requestBytes = try request.serializedData()
        let successBytes = try success.serializedData()
        let rejectionBytes = try rejection?.serializedData()
        for outcome: FixtureOutcome in [.accepted, .rejected, .unavailable] {
            let plan = ReplyPlan(method: method, request: requestBytes, outcome: outcome,
                                 success: successBytes, rejection: rejectionBytes)
            let fixture = provider(plan)
            let server = try Server.insecure(group: group).withServiceProviders([fixture])
                .bind(host: "127.0.0.1", port: 0).wait()
            defer { _ = try? server.close().wait() }
            let channel = ClientConnection.insecure(group: group)
                .connect(host: "127.0.0.1", port: try XCTUnwrap(server.channel.localAddress?.port))
            defer { _ = try? channel.close().wait() }
            let call = invoke(channel, group).toBlocking(timeout: 3)
            switch outcome {
            case .accepted: XCTAssertEqual(try call.single(), expected, file: file, line: line)
            case .rejected: XCTAssertThrowsError(try call.single(), file: file, line: line) {
                XCTAssertEqual(checkError($0), "rejected by fixture", file: file, line: line)
            }
            case .unavailable: XCTAssertThrowsError(try call.single(), file: file, line: line) {
                XCTAssertEqual(($0 as? GRPCStatus)?.code, .unavailable, file: file, line: line)
            }
            }
        }
    }
'''

def main():
    gen = Path(sys.argv[1])
    cases = []
    for domain, method, args, data, expected, *tail in CASES:
        request, project = (tail + ["", ""])[:2]
        name = NAMES[domain]
        rpc = f"Mavsdk_Rpc_{name}"
        api = method[0].lower() + method[1:]
        model = (gen / f"{name}.swift").read_text()
        m = re.search(rf"public func {api}\([^\n]*\n(.*?)(?=\n    \}})", model, flags=re.S)
        assert m is not None, (name, method)
        result = re.search(r"response\.response\.wait\(\)\.(\w+Result)", m[1])
        result = "cameraResult" if (domain, method) == ("camera", "ListPhotos") else result[1] if result else None
        result_success = f"        success.{result}.result = .success" if result else ""
        rejected_setup = f"""        var rejected = {rpc}_{method}Response()
        rejected.{result}.result = .UNRECOGNIZED(23456)
        rejected.{result}.resultStr = "rejected by fixture"
""" if result else ""
        rejection = "rejected" if result else "nil"
        checker = f"($0 as? {name}.{name}Error)?.description" if result else "($0 as? GRPCStatus)?.message"
        before = ""
        if "setting: setting" in args:
            before = '        let setting = Camera.Setting(settingID: "fixture", settingDescription: "", option: .init(optionID: "a", optionDescription: ""), isRange: false)\n'
        if "param: floatParam" in args:
            before = '        let floatParam = ComponentInformationServer.FloatParam(name: "fixture", shortDescription: "", longDescription: "", unit: "", decimalPlaces: 2, startValue: 1, defaultValue: 2, minValue: 0, maxValue: 3)\n'
        if "imu: imu" in args:
            before = """        let imu = TelemetryServer.Imu(
            accelerationFrd: .init(forwardMS2: 0, rightMS2: 0, downMS2: 0),
            angularVelocityFrd: .init(forwardRadS: 0, rightRadS: 0, downRadS: 0),
            magneticFieldFrd: .init(forwardGauss: 0, rightGauss: 0, downGauss: 0),
            temperatureDegc: 1.25, timestampUs: UInt64.max)
"""
        const = "var" if request else "let"
        req = f"\n        request.{request}" if request else ""
        reply = f"\n        success.{data}" if data else ""
        invoke = f"client.{api}({args})"
        if expected is True:
            invoke += ".andThen(Single.just(true))"
            expected = "true"
        else:
            invoke += project
        cases.append(f'''    func test{name}{method}() throws {{
{before}        {const} request = {rpc}_{method}Request(){req}
        var success = {rpc}_{method}Response()
{result_success}{reply}
{rejected_setup}        try verify(Local{name}Provider.init, "{method}", request: request,
                   success: success, rejection: {rejection}, expected: {expected},
                   checkError: {{ {checker} }}) {{ channel, group in
            let service = {rpc}_{name}ServiceClient(
                channel: channel, defaultCallOptions: .init(timeLimit: .timeout(.seconds(2))))
            let client = {name}(service: service, scheduler: MainScheduler.instance, eventLoopGroup: group)
            return {invoke}
        }}
    }}
''')
    providers = []
    for domain, name in NAMES.items():
        proto = f"Mavsdk_Rpc_{name}_{name}ServiceProvider"
        conformance = (gen / f"{domain}.grpc.swift").read_text().split(f"internal protocol {proto}:", 1)[1].split("\n}", 1)[0]
        cases_for_domain = {m[0].lower() + m[1:]: m for d, m, *_ in CASES if d == domain}
        class_body = [
            f"private final class Local{name}Provider: {proto} {{",
            f"    let interceptors: Mavsdk_Rpc_{name}_{name}ServiceServerInterceptorFactoryProtocol? = nil",
            "    private let plan: ReplyPlan",
            "    init(_ plan: ReplyPlan) { self.plan = plan }",
        ]
        for signature in re.findall(r"^  (func [^\n]+)", conformance, re.M):
            method = re.match(r"func (\w+)", signature)[1]
            class_body.append("    " + signature + " {")
            if method in cases_for_domain:
                rpc = cases_for_domain.pop(method)
                class_body.append(f'        plan.handle("{rpc}", request: request, context: context)')
            else:
                class_body.append("        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))")
            class_body.append("    }")
        if cases_for_domain:
            raise ValueError((name, cases_for_domain))
        providers.append("\n".join(class_body + ["}"]))
    header = HEADER.replace("__PROVIDERS__", "\n\n".join(providers))
    Path(sys.argv[2]).write_text(header + "\n".join(cases) + "}\n")

if __name__ == "__main__":
    main()
