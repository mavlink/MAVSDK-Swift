#!/usr/bin/env python3
"""Fixture-backed result/lifetime tests for allowlisted observer/progress streams."""
import re
import sys
from pathlib import Path

# domain, method, reply, public observable, fields to change, projection, expected
OBSERVERS = [
    ("camera", "SubscribeVideoStreamInfo", "VideoStreamInfoResponse", "videoStreamInfo", "update.videoStreamInfo.settings.horizontalResolutionPix = 640", ".map { $0.settings.horizontalResolutionPix }", "UInt32(640)"),
    ("camera", "SubscribeCaptureInfo", "CaptureInfoResponse", "captureInfo", "captureInfo.index = 42", ".map(\\.index)", "Int32(42)"),
    ("component_information", "SubscribeFloatParam", "FloatParamResponse", "floatParam", 'paramUpdate.name = "mic-check"', ".map(\\.name)", '"mic-check"'),
    ("component_information_server", "SubscribeFloatParam", "FloatParamResponse", "floatParam", 'paramUpdate.name = "mic-check"', ".map(\\.name)", '"mic-check"'),
    ("gimbal", "SubscribeControl", "ControlResponse", "control", "controlStatus.controlMode = .secondary", ".map { $0.controlMode == .secondary }", "true"),
    ("mission", "SubscribeMissionProgress", "MissionProgressResponse", "missionProgress", "missionProgress.current = 7", ".map(\\.current)", "Int32(7)"),
    ("mission_raw", "SubscribeMissionProgress", "MissionProgressResponse", "missionProgress", "missionProgress.current = 9", ".map(\\.current)", "Int32(9)"),
    ("mission_raw", "SubscribeMissionChanged", "MissionChangedResponse", "missionChanged", "missionChanged = true", "", "true"),
    ("telemetry", "SubscribeCameraAttitudeQuaternion", "AttitudeQuaternionResponse", "cameraAttitudeQuaternion", "attitudeQuaternion.timestampUs = UInt64.max", ".map(\\.timestampUs)", "UInt64.max"),
    ("telemetry", "SubscribeCameraAttitudeEuler", "AttitudeEulerResponse", "cameraAttitudeEuler", "attitudeEuler.timestampUs = 17", ".map(\\.timestampUs)", "UInt64(17)"),
    ("telemetry", "SubscribeFlightMode", "FlightModeResponse", "flightMode", "flightMode = .hold", ".map { $0 == .hold }", "true"),
    ("transponder", "SubscribeTransponder", "TransponderResponse", "transponder", 'transponder.altitudeType = .geometric; reading.transponder.callsign = "FIXTURE"', '.map { $0.altitudeType == .geometric && $0.callsign == "FIXTURE" }', 'true'),
]

PROGRESS = [
    ("calibration", "SubscribeCalibrate"+m, "Calibrate"+m+"Response",
     "calibrate"+m+"()", "progressData.progress = 0.25; reading.progressData.hasProgress_p = true", ".map(\\.progress)", "Float(0.25)", "")
    for m in ("Gyro", "Accelerometer", "Magnetometer", "LevelHorizon", "GimbalAccelerometer")
] + [
    ("ftp", "SubscribeDownload", "DownloadResponse", 'download(remoteFilePath: "/fixture/a", localDir: "/fixture/b")',
     "progressData.bytesTransferred = 7", ".map(\\.bytesTransferred)", "UInt32(7)", 'remoteFilePath = "/fixture/a"; request.localDir = "/fixture/b"'),
    ("ftp", "SubscribeUpload", "UploadResponse", 'upload(localFilePath: "/fixture/a", remoteDir: "/fixture/b")',
     "progressData.bytesTransferred = 7", ".map(\\.bytesTransferred)", "UInt32(7)", 'localFilePath = "/fixture/a"; request.remoteDir = "/fixture/b"'),
    ("mission", "SubscribeDownloadMissionWithProgress", "DownloadMissionWithProgressResponse", 'downloadMissionWithProgress()',
     "progressData.progress = 0.25", ".map(\\.progress)", "Float(0.25)", ""),
]

HEADER = r'''// Loopback only; all unlisted routes reject. No native server or device activity.
import Foundation
import GRPC
import NIO
import RxBlocking
import RxSwift
import SwiftProtobuf
import XCTest
@testable import Mavsdk

private final class ObserverFixturePlan {
    let method: String
    let request: Data
    let replies: [Data]

    init(method: String, request: Data, replies: [Data]) {
        self.method = method
        self.request = request
        self.replies = replies
    }

    func handle<Request: SwiftProtobuf.Message, Reply: SwiftProtobuf.Message>(
        _ method: String, request observed: Request, context: StreamingResponseCallContext<Reply>
    ) -> EventLoopFuture<GRPCStatus> {
        guard method == self.method else {
            return context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
        }
        do {
            guard try observed.serializedData() == self.request else {
                return context.eventLoop.makeFailedFuture(GRPCStatus(code: .invalidArgument))
            }
            let replies = try self.replies.map { try Reply(serializedData: $0) }
            return replies.reduce(context.eventLoop.makeSucceededFuture(())) { tail, reply in
                tail.flatMap { context.sendResponse(reply) }
            }.map { .ok }
        } catch {
            return context.eventLoop.makeFailedFuture(error)
        }
    }
}

__PROVIDERS__

final class ObserverAdapterContractTests: XCTestCase {
    private func verify<Request: SwiftProtobuf.Message, Reply: SwiftProtobuf.Message, Output: Equatable>(
        _ provider: (ObserverFixturePlan) -> CallHandlerProvider, _ method: String,
        request: Request, replies: [Reply], expected: [Output], reject: Reply? = nil,
        errorDescription: ((Error) -> String?)? = nil,
        invoke: (ClientConnection, MultiThreadedEventLoopGroup, Int?) throws -> [Output],
        file: StaticString = #filePath, line: UInt = #line
    ) throws {
        let group = MultiThreadedEventLoopGroup(numberOfThreads: 2)
        defer { try? group.syncShutdownGracefully() }
        let requestBytes = try request.serializedData()
        var sequences = [replies]
        if let reject { sequences.append([reject]) }
        for (index, sequence) in sequences.enumerated() {
            let plan = ObserverFixturePlan(method: method, request: requestBytes,
                                           replies: try sequence.map { try $0.serializedData() })
            let server = try Server.insecure(group: group).withServiceProviders([provider(plan)])
                .bind(host: "127.0.0.1", port: 0).wait()
            defer { _ = try? server.close().wait() }
            let channel = ClientConnection.insecure(group: group)
                .connect(host: "127.0.0.1", port: try XCTUnwrap(server.channel.localAddress?.port))
            defer { _ = try? channel.close().wait() }
            if index == 0 {
                let limit = reject == nil ? expected.count : nil
                XCTAssertEqual(try invoke(channel, group, limit), expected, file: file, line: line)
            } else {
                XCTAssertThrowsError(try invoke(channel, group, nil), file: file, line: line) {
                    XCTAssertEqual(errorDescription?($0), "fixture stream refused", file: file, line: line)
                }
            }
        }
    }
'''

def main():
    source, output = map(Path, sys.argv[1:])
    cases = {}
    lines = []
    for item in OBSERVERS + PROGRESS:
        domain, method, reply, call, reply_fields, projection, value, *request_fields = item
        name = "".join(x.capitalize() for x in domain.split("_"))
        api = method[0].lower() + method[1:]
        cases.setdefault((domain, name), set()).add(api)
        rpc = f"Mavsdk_Rpc_{name}"
        is_progress = bool(request_fields)
        mut_req = "\n        request." + request_fields[0] if is_progress and request_fields[0] else ""
        const = "var" if mut_req else "let"
        setup = ""
        fixture_opts = ""
        if is_progress:
            result = {"ftp": "ftpResult", "mission": "missionResult", "calibration": "calibrationResult"}[domain]
            setup = f'''        reading.{result}.result = .next
        var done = {rpc}_{reply}()
        done.{result}.result = .success
        var denied = {rpc}_{reply}()
        denied.{result}.result = .UNRECOGNIZED(654)
        denied.{result}.resultStr = "fixture stream refused"
'''
            fixture_opts = f''', reject: denied,
                   errorDescription: {{ ($0 as? {name}.{name}Error)?.description }}'''
        lines.append(f'''    func test{name}{method}() throws {{
        {const} request = {rpc}_{method}Request(){mut_req}
        var reading = {rpc}_{reply}()
        reading.{reply_fields}
{setup}        try verify(Local{name}Observer.init, "{api}", request: request,
                   replies: [reading{", done" if is_progress else ""}], expected: [{value}]{fixture_opts}) {{ channel, group, limit in
            let service = {rpc}_{name}ServiceClient(channel: channel,
                defaultCallOptions: .init(timeLimit: .timeout(.seconds(2))))
            let adapter = {name}(service: service, scheduler: MainScheduler.instance, eventLoopGroup: group)
            return try withExtendedLifetime(adapter) {{
                let stream = adapter.{call}{projection}
                return try (limit.map {{stream.take($0)}} ?? stream).toBlocking(timeout: 3).toArray()
            }}
        }}
    }}
''')
    providers = []
    for (domain,name), chosen in cases.items():
        head = f"Mavsdk_Rpc_{name}_{name}ServiceProvider"
        proto = (source / f"{domain}.grpc.swift").read_text().split(f"internal protocol {head}:", 1)[1].split("\n}",1)[0]
        body = [
            f"private final class Local{name}Observer: {head} {{",
            f"    let interceptors: Mavsdk_Rpc_{name}_{name}ServiceServerInterceptorFactoryProtocol? = nil",
            "    private let plan: ObserverFixturePlan",
            "    init(_ plan: ObserverFixturePlan) { self.plan = plan }",
        ]
        for signature in re.findall(r"^  (func [^\n]+)", proto, re.M):
            api = re.match(r"func (\w+)", signature)[1]
            body.append("    " + signature + " {")
            if api in chosen:
                chosen.remove(api)
                body.append(f'        plan.handle("{api}", request: request, context: context)')
            else:
                body.append("        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))")
            body.append("    }")
        if chosen:
            raise ValueError((name, chosen))
        providers.append("\n".join(body + ["}"]))
    output.write_text(HEADER.replace("__PROVIDERS__", "\n\n".join(providers)) + "\n".join(lines) + "}\n")

if __name__ == "__main__":
    main()
