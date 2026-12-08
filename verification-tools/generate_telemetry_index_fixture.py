#!/usr/bin/env python3
"""Generate the exhaustive test provider using the existing generated service dispatch.

Only explicitly reviewed read-only diagnostics have success handlers.
All unlisted routes have a fixture error and no side effects.
"""
import argparse
from pathlib import Path
import re

p = argparse.ArgumentParser(description=__doc__)
p.add_argument("generated_service", type=Path)
p.add_argument("output", type=Path)
args = p.parse_args()
service = args.generated_service.read_text()
protocol = service.split("internal protocol Mavsdk_Rpc_Telemetry_TelemetryServiceProvider:", 1)[1].split("\n}", 1)[0]
allowed = {
    "subscribePosition": "Position",
    "subscribeAttitudeQuaternion": "AttitudeQuaternion",
    "subscribeAttitudeEuler": "AttitudeEuler",
    "subscribeAttitudeAngularVelocityBody": "AttitudeAngularVelocityBody",
    "subscribeGpsInfo": "GpsInfo",
    "subscribeHeading": "Heading",
    "subscribeOdometry": "Odometry",
    "subscribePositionVelocityNed": "PositionVelocityNed",
    "subscribeInAir": "InAir",
    "subscribeArmed": "Armed",
    "subscribeLandedState": "LandedState",
    "subscribeVtolState": "VtolState",
    "subscribeRawGps": "RawGps",
    "subscribeFixedwingMetrics": "FixedwingMetrics",
    "subscribeGroundTruth": "GroundTruth",
    "subscribeDistanceSensor": "DistanceSensor",
    "subscribeImu": "Imu",
    "subscribeScaledImu": "ScaledImu",
    "subscribeRawImu": "RawImu",
    "subscribeRcStatus": "RcStatus",
    "subscribeVelocityNed": "VelocityNed",
    "subscribeHealthAllOk": "HealthAllOk",
}
remaining = set(allowed)
lines = [
    "// Generated test fixture; all unlisted routes deliberately return unimplemented.",
    "import GRPC", "import NIO", "@testable import Mavsdk", "",
    "final class GeneratedTelemetryIndexFixture: Mavsdk_Rpc_Telemetry_TelemetryServiceProvider {",
    "    let interceptors: Mavsdk_Rpc_Telemetry_TelemetryServiceServerInterceptorFactoryProtocol? = nil",
    "    var terminalStatus: GRPCStatus = .ok",
]
for name, response in allowed.items():
    lines.append(f"    var {name}Replies: [Mavsdk_Rpc_Telemetry_{response}Response] = []")
for row in protocol.splitlines():
    line = row.strip()
    if not line.startswith("func "):
        continue
    name = re.match(r"func (\w+)\(", line)[1]
    lines.extend(["", f"    {line} {{"])
    if name in allowed:
        remaining.remove(name)
        lines.extend([
            f"        {name}Replies.reduce(context.eventLoop.makeSucceededFuture(())) {{ chain, reply in",
            "            chain.flatMap { context.sendResponse(reply) }",
            "        }.map { self.terminalStatus }",
        ])
    else:
        lines.append("        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))")
    lines.append("    }")
if remaining:
    raise ValueError(f"Pinned service routes missing: {sorted(remaining)}")
lines.append("}")
args.output.write_text("\n".join(lines) + "\n")
