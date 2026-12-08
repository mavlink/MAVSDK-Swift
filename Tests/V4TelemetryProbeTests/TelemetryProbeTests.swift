import GRPC
import NIO
import RxBlocking
import RxSwift
import XCTest
@testable import V4TelemetryProbe

private typealias PositionFrame = Mavsdk_Rpc_Telemetry_PositionResponse
private typealias AttitudeFrame = Mavsdk_Rpc_Telemetry_AttitudeEulerResponse

private final class TelemetryFixture: Mavsdk_Rpc_Telemetry_TelemetryServiceProvider {
    let positions: [PositionFrame]
    let attitudes: [AttitudeFrame]
    let status: GRPCStatus
    init(positions: [PositionFrame] = [], attitudes: [AttitudeFrame] = [], status: GRPCStatus = .ok) {
        self.positions = positions
        self.attitudes = attitudes
        self.status = status
    }
    let interceptors: Mavsdk_Rpc_Telemetry_TelemetryServiceServerInterceptorFactoryProtocol? = nil

    func subscribePosition(request: Mavsdk_Rpc_Telemetry_SubscribePositionRequest,
                           context: StreamingResponseCallContext<PositionFrame>) -> EventLoopFuture<GRPCStatus> {
        guard !positions.isEmpty else { return context.eventLoop.makeSucceededFuture(status) }
        return context.sendResponses(positions).map { self.status }
    }

    func subscribeAttitudeEuler(request: Mavsdk_Rpc_Telemetry_SubscribeAttitudeEulerRequest,
                                context: StreamingResponseCallContext<AttitudeFrame>) -> EventLoopFuture<GRPCStatus> {
        guard !attitudes.isEmpty else { return context.eventLoop.makeSucceededFuture(status) }
        return context.sendResponses(attitudes).map { self.status }
    }
}

final class TelemetryProbeTests: XCTestCase {
    private func withProbe(_ fixture: TelemetryFixture, _ test: (TelemetryProbe) throws -> Void) throws {
        let group = MultiThreadedEventLoopGroup(numberOfThreads: 2)
        defer { try? group.syncShutdownGracefully() }
        let server = try Server.insecure(group: group).withServiceProviders([fixture])
            .bind(host: "127.0.0.1", port: 0).wait()
        defer { _ = try? server.close().wait() }
        let port = try XCTUnwrap(server.channel.localAddress?.port)
        let channel = ClientConnection.insecure(group: group).connect(host: "127.0.0.1", port: port)
        defer { _ = try? channel.close().wait() }
        try test(TelemetryProbe(service: .init(channel: channel)))
    }

    func testPositionFramesArriveInOrder() throws {
        var first = PositionFrame()
        first.position.latitudeDeg = 30
        first.position.longitudeDeg = -97
        first.position.absoluteAltitudeM = 150
        var second = first
        second.position.latitudeDeg = 30.001
        second.position.relativeAltitudeM = 2
        try withProbe(.init(positions: [first, second])) { probe in
            let values = try probe.positions().toBlocking(timeout: 3).toArray()
            XCTAssertEqual(values.map(\.latitudeDeg), [30, 30.001])
            XCTAssertEqual(values.map(\.relativeAltitudeM), [0, 2])
        }
    }

    func testAttitudeUsesExactV4TimestampField() throws {
        var first = AttitudeFrame()
        first.attitudeEuler.yawDeg = 80
        first.attitudeEuler.timestampUs = 1_000
        var second = first
        second.attitudeEuler.yawDeg = 85
        second.attitudeEuler.timestampUs = 2_000
        try withProbe(.init(attitudes: [first, second])) { probe in
            let values = try probe.attitudes().toBlocking(timeout: 3).toArray()
            XCTAssertEqual(values.map(\.yawDeg), [80, 85])
            XCTAssertEqual(values.map(\.timestampUs), [1_000, 2_000])
        }
    }

    func testIndependentEulerWireBytesPreserveTimestamp() throws {
        // Field 3 (float 80, little endian), then field 4 (varint 1000).
        let bytes = Data([29, 0, 0, 160, 66, 32, 232, 7])
        let attitude = try Mavsdk_Rpc_Telemetry_EulerAngle(serializedData: bytes)
        XCTAssertEqual(attitude.yawDeg, 80)
        XCTAssertEqual(attitude.timestampUs, 1_000)
        XCTAssertEqual(try attitude.serializedData(), bytes)
    }

    func testMissingFramesAreRejected() throws {
        try withProbe(.init(positions: [.init()], attitudes: [.init()])) { probe in
            XCTAssertThrowsError(try probe.positions().toBlocking(timeout: 3).toArray()) {
                XCTAssertEqual($0 as? TelemetryProbeError, .missingPosition)
            }
            XCTAssertThrowsError(try probe.attitudes().toBlocking(timeout: 3).toArray()) {
                XCTAssertEqual($0 as? TelemetryProbeError, .missingAttitude)
            }
        }
    }

    func testInvalidFramesAreRejected() throws {
        var position = PositionFrame()
        position.position.latitudeDeg = 91
        var attitude = AttitudeFrame()
        attitude.attitudeEuler.yawDeg = .nan
        try withProbe(.init(positions: [position], attitudes: [attitude])) { probe in
            XCTAssertThrowsError(try probe.positions().toBlocking(timeout: 3).toArray()) {
                XCTAssertEqual($0 as? TelemetryProbeError, .invalidPosition)
            }
            XCTAssertThrowsError(try probe.attitudes().toBlocking(timeout: 3).toArray()) {
                XCTAssertEqual($0 as? TelemetryProbeError, .invalidAttitude)
            }
        }
    }

    func testServerErrorPropagates() throws {
        try withProbe(.init(status: GRPCStatus(code: .unavailable, message: "fixture offline"))) { probe in
            XCTAssertThrowsError(try probe.positions().toBlocking(timeout: 3).toArray()) {
                XCTAssertEqual(($0 as? GRPCStatus)?.code, .unavailable)
            }
        }
    }
}
