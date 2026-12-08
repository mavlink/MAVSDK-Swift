import GRPC
import NIO
import RxBlocking
import RxSwift
import XCTest
@testable import Mavsdk

private typealias PositionFrame = Mavsdk_Rpc_Telemetry_PositionResponse
private typealias AttitudeFrame = Mavsdk_Rpc_Telemetry_AttitudeEulerResponse

final class TelemetryProbeTests: XCTestCase {
    private func withProbe(
        positions: [PositionFrame] = [],
        attitudes: [AttitudeFrame] = [],
        status: GRPCStatus = .ok,
        _ test: (TelemetryProbe) throws -> Void
    ) throws {
        let fixture = GeneratedTelemetryIndexFixture()
        fixture.subscribePositionReplies = positions
        fixture.subscribeAttitudeEulerReplies = attitudes
        fixture.terminalStatus = status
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
        try withProbe(positions: [first, second]) { probe in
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
        try withProbe(attitudes: [first, second]) { probe in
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
        try withProbe(positions: [.init()], attitudes: [.init()]) { probe in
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
        try withProbe(positions: [position], attitudes: [attitude]) { probe in
            XCTAssertThrowsError(try probe.positions().toBlocking(timeout: 3).toArray()) {
                XCTAssertEqual($0 as? TelemetryProbeError, .invalidPosition)
            }
            XCTAssertThrowsError(try probe.attitudes().toBlocking(timeout: 3).toArray()) {
                XCTAssertEqual($0 as? TelemetryProbeError, .invalidAttitude)
            }
        }
    }

    func testServerErrorPropagates() throws {
        try withProbe(status: GRPCStatus(code: .unavailable, message: "fixture offline")) { probe in
            XCTAssertThrowsError(try probe.positions().toBlocking(timeout: 3).toArray()) {
                XCTAssertEqual(($0 as? GRPCStatus)?.code, .unavailable)
            }
        }
    }
}

// Validation helper lives only in the test module and uses the SDK wire types.
private enum TelemetryProbeError: Error, Equatable {
    case missingPosition
    case missingAttitude
    case invalidPosition
    case invalidAttitude
}

private struct TelemetryProbe {
    typealias Client = Mavsdk_Rpc_Telemetry_TelemetryServiceClient
    typealias Position = Mavsdk_Rpc_Telemetry_Position
    typealias Attitude = Mavsdk_Rpc_Telemetry_EulerAngle

    let service: Client
    private let scheduler = SerialDispatchQueueScheduler(qos: .default)

    func positions() -> Observable<Position> {
        receive(start: { callback in
            service.subscribePosition(.init(), handler: callback)
        }) { response in
            guard response.hasPosition else { throw TelemetryProbeError.missingPosition }
            let position = response.position
            guard (-90...90).contains(position.latitudeDeg),
                  (-180...180).contains(position.longitudeDeg),
                  position.absoluteAltitudeM.isFinite, position.relativeAltitudeM.isFinite
            else { throw TelemetryProbeError.invalidPosition }
            return position
        }
    }

    func attitudes() -> Observable<Attitude> {
        receive(start: { callback in
            service.subscribeAttitudeEuler(.init(), handler: callback)
        }) { response in
            guard response.hasAttitudeEuler else { throw TelemetryProbeError.missingAttitude }
            let attitude = response.attitudeEuler
            guard attitude.rollDeg.isFinite, attitude.pitchDeg.isFinite, attitude.yawDeg.isFinite
            else { throw TelemetryProbeError.invalidAttitude }
            return attitude
        }
    }

    private func receive<Request, Response, Value>(
        start: @escaping (@escaping (Response) -> Void) -> ServerStreamingCall<Request, Response>,
        decode: @escaping (Response) throws -> Value
    ) -> Observable<Value> {
        Observable<Response>.create { observer in
            let call = start { observer.onNext($0) }
            call.status.whenComplete { result in
                switch result {
                case .success(let status) where status.code == .ok: observer.onCompleted()
                case .success(let status): observer.onError(status)
                case .failure(let error): observer.onError(error)
                }
            }
            return Disposables.create { call.cancel(promise: nil) }
        }
        .observe(on: scheduler)
        .map(decode)
    }
}
