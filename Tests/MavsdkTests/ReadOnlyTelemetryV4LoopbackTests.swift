import Foundation
import GRPC
import NIO
import RxBlocking
import RxSwift
import XCTest
@testable import Mavsdk

private typealias BatteryReply = Mavsdk_Rpc_Telemetry_BatteryResponse

private final class TelemetryFixtureService: CallHandlerProvider {
    var serviceName: Substring { "mavsdk.rpc.telemetry.TelemetryService" }
    let replies: [BatteryReply]
    let status: GRPCStatus

    let health: [Mavsdk_Rpc_Telemetry_HealthResponse]
    let messages: [Mavsdk_Rpc_Telemetry_StatusTextResponse]
    let pressures: [Mavsdk_Rpc_Telemetry_ScaledPressureResponse]
    let times: [Mavsdk_Rpc_Telemetry_UnixEpochTimeResponse]
    let altitudes: [Mavsdk_Rpc_Telemetry_AltitudeResponse]
    let homes: [Mavsdk_Rpc_Telemetry_HomeResponse]

    init(replies: [BatteryReply] = [], health: [Mavsdk_Rpc_Telemetry_HealthResponse] = [],
         messages: [Mavsdk_Rpc_Telemetry_StatusTextResponse] = [],
         pressures: [Mavsdk_Rpc_Telemetry_ScaledPressureResponse] = [],
         times: [Mavsdk_Rpc_Telemetry_UnixEpochTimeResponse] = [],
         altitudes: [Mavsdk_Rpc_Telemetry_AltitudeResponse] = [],
         homes: [Mavsdk_Rpc_Telemetry_HomeResponse] = [], status: GRPCStatus = .ok) {
        self.replies = replies
        self.health = health
        self.messages = messages
        self.pressures = pressures
        self.times = times
        self.altitudes = altitudes
        self.homes = homes
        self.status = status
    }

    func handle(method name: Substring, context: CallHandlerContext) -> GRPCServerHandlerProtocol? {
        switch name {
        case "SubscribeBattery":
            return ServerStreamingServerHandler(
                context: context,
                requestDeserializer: ProtobufDeserializer<Mavsdk_Rpc_Telemetry_SubscribeBatteryRequest>(),
                responseSerializer: ProtobufSerializer<Mavsdk_Rpc_Telemetry_BatteryResponse>(),
                interceptors: [],
                userFunction: { _, call in self.send(self.replies, to: call) }
            )
        case "SubscribeHealth":
            return ServerStreamingServerHandler(
                context: context,
                requestDeserializer: ProtobufDeserializer<Mavsdk_Rpc_Telemetry_SubscribeHealthRequest>(),
                responseSerializer: ProtobufSerializer<Mavsdk_Rpc_Telemetry_HealthResponse>(),
                interceptors: [],
                userFunction: { _, call in self.send(self.health, to: call) }
            )
        case "SubscribeStatusText":
            return ServerStreamingServerHandler(
                context: context,
                requestDeserializer: ProtobufDeserializer<Mavsdk_Rpc_Telemetry_SubscribeStatusTextRequest>(),
                responseSerializer: ProtobufSerializer<Mavsdk_Rpc_Telemetry_StatusTextResponse>(),
                interceptors: [],
                userFunction: { _, call in self.send(self.messages, to: call) }
            )
        case "SubscribeScaledPressure":
            return ServerStreamingServerHandler(
                context: context,
                requestDeserializer: ProtobufDeserializer<Mavsdk_Rpc_Telemetry_SubscribeScaledPressureRequest>(),
                responseSerializer: ProtobufSerializer<Mavsdk_Rpc_Telemetry_ScaledPressureResponse>(),
                interceptors: [],
                userFunction: { _, call in self.send(self.pressures, to: call) }
            )
        case "SubscribeUnixEpochTime":
            return ServerStreamingServerHandler(
                context: context,
                requestDeserializer: ProtobufDeserializer<Mavsdk_Rpc_Telemetry_SubscribeUnixEpochTimeRequest>(),
                responseSerializer: ProtobufSerializer<Mavsdk_Rpc_Telemetry_UnixEpochTimeResponse>(),
                interceptors: [],
                userFunction: { _, call in self.send(self.times, to: call) }
            )
        case "SubscribeAltitude":
            return ServerStreamingServerHandler(
                context: context,
                requestDeserializer: ProtobufDeserializer<Mavsdk_Rpc_Telemetry_SubscribeAltitudeRequest>(),
                responseSerializer: ProtobufSerializer<Mavsdk_Rpc_Telemetry_AltitudeResponse>(),
                interceptors: [],
                userFunction: { _, call in self.send(self.altitudes, to: call) }
            )
        case "SubscribeHome":
            return ServerStreamingServerHandler(
                context: context,
                requestDeserializer: ProtobufDeserializer<Mavsdk_Rpc_Telemetry_SubscribeHomeRequest>(),
                responseSerializer: ProtobufSerializer<Mavsdk_Rpc_Telemetry_HomeResponse>(),
                interceptors: [],
                userFunction: { _, call in self.send(self.homes, to: call) }
            )
        default: return nil
        }
    }

    private func send<Reply>(_ responses: [Reply], to context: StreamingResponseCallContext<Reply>) -> EventLoopFuture<GRPCStatus> {
        responses.reduce(context.eventLoop.makeSucceededFuture(())) { sent, reply in
            sent.flatMap { context.sendResponse(reply) }
        }.map { self.status }
    }
}

final class ReadOnlyTelemetryV4LoopbackTests: XCTestCase {
    private func withTelemetry<T>(_ fixture: TelemetryFixtureService, _ run: (Telemetry) throws -> T) throws -> T {
        let group = MultiThreadedEventLoopGroup(numberOfThreads: 2)
        defer { try? group.syncShutdownGracefully() }
        let server = try Server.insecure(group: group)
            .withServiceProviders([fixture])
            .bind(host: "127.0.0.1", port: 0).wait()
        defer { _ = try? server.close().wait() }
        let channel = ClientConnection.insecure(group: group)
            .connect(host: "127.0.0.1", port: try XCTUnwrap(server.channel.localAddress?.port))
        defer { _ = try? channel.close().wait() }
        let service = Mavsdk_Rpc_Telemetry_TelemetryServiceClient(channel: channel)
        let telemetry = Telemetry(service: service, scheduler: ConcurrentDispatchQueueScheduler(qos: .default), eventLoopGroup: group)
        return try run(telemetry)
    }

    private func receive(_ replies: [BatteryReply], status: GRPCStatus = .ok) throws -> [Telemetry.Battery] {
        try withTelemetry(TelemetryFixtureService(replies: replies, status: status)) {
            try $0.battery.toBlocking(timeout: 3).toArray()
        }
    }

    func testBatteryStreamKeepsPackIDsAndZeroChargeInOrder() throws {
        let a = BatteryReply.with { $0.battery.id = 7; $0.battery.remainingPercent = 80 }
        let b = BatteryReply.with { $0.battery.id = 2; $0.battery.remainingPercent = 0 }
        let packets = try receive([a, b])
        XCTAssertEqual(packets.map(\.id), [7, 2])
        XCTAssertEqual(packets.map(\.stateOfChargePercent), [80, 0])
        XCTAssertEqual(packets.map(\.remainingPercent), [0.8, 0])
    }

    func testUnavailableBatteryMeasurementsUseNilButMeasuredZeroStaysZero() throws {
        let reply = BatteryReply.with {
            $0.battery.temperatureDegc = .nan
            $0.battery.currentBatteryA = 0
            $0.battery.capacityConsumedAh = .nan
            $0.battery.timeRemainingS = .nan
        }
        let battery = try XCTUnwrap(try receive([reply]).first)
        XCTAssertNil(battery.temperatureCelsius)
        XCTAssertEqual(battery.currentAmps, 0)
        XCTAssertNil(battery.consumedAmpHours)
        XCTAssertNil(battery.remainingSeconds)
        XCTAssertTrue(battery.rpcBattery.temperatureDegc.isNaN)
    }

    func testMissingBatteryCannotBecomeEmptyPack() throws {
        XCTAssertThrowsError(try receive([.init()])) {
            XCTAssertEqual(($0 as? Telemetry.RuntimeTelemetryError)?.description, "Missing battery payload")
        }
    }

    func testStatusErrorReachesConsumer() throws {
        XCTAssertThrowsError(try receive([], status: .init(code: .unavailable))) {
            XCTAssertEqual(($0 as? GRPCStatus)?.code, .unavailable)
        }
    }
    func testHealthAllowsExplicitAllFalseThenReportsNewFacts() throws {
        let a = Mavsdk_Rpc_Telemetry_HealthResponse.with { $0.health = .init() }
        let b = Mavsdk_Rpc_Telemetry_HealthResponse.with { $0.health.isGyrometerCalibrationOk = true }
        let values = try withTelemetry(.init(health: [a, b])) {
            try $0.health.toBlocking(timeout: 3).toArray()
        }
        XCTAssertEqual(values.map(\.isGyrometerCalibrationOk), [false, true])
        XCTAssertEqual(values.map(\.isAccelerometerCalibrationOk), [false, false])
    }

    func testMissingHealthIsNotAnAllFalseReport() throws {
        try withTelemetry(.init(health: [.init()])) {
            XCTAssertThrowsError(try $0.health.toBlocking(timeout: 3).toArray()) {
                XCTAssertEqual(($0 as? Telemetry.RuntimeTelemetryError)?.description, "Missing health payload")
            }
        }
    }

    func testStatusTextKeepsUnicodeAndFutureSeverity() throws {
        let reply = Mavsdk_Rpc_Telemetry_StatusTextResponse.with {
            $0.statusText.type = .UNRECOGNIZED(95)
            $0.statusText.text = "Fixture: café"
        }
        let values = try withTelemetry(.init(messages: [reply])) {
            try $0.statusText.toBlocking(timeout: 3).toArray()
        }
        XCTAssertEqual(values.map(\.type), [.UNRECOGNIZED(95)])
        XCTAssertEqual(values.map(\.text), ["Fixture: café"])
    }

    func testStatusTextRejectsAbsentPayloadAndReportsDisconnect() throws {
        try withTelemetry(.init(messages: [.init()])) {
            XCTAssertThrowsError(try $0.statusText.toBlocking(timeout: 3).toArray()) {
                XCTAssertEqual(($0 as? Telemetry.RuntimeTelemetryError)?.description, "Missing statusText payload")
            }
        }
        try withTelemetry(.init(status: .init(code: .unavailable))) {
            XCTAssertThrowsError(try $0.statusText.toBlocking(timeout: 3).toArray()) {
                XCTAssertEqual(($0 as? GRPCStatus)?.code, .unavailable)
            }
        }
    }

    func testClockUsesFullWidthMicrosecondsAndRetainsZero() throws {
        let max = Data([8] + [UInt8](repeating: 255, count: 9) + [1])
        let latest = try Mavsdk_Rpc_Telemetry_UnixEpochTimeResponse(serializedData: max)
        let values = try withTelemetry(.init(times: [.init(), latest])) {
            try $0.unixEpochTime.toBlocking(timeout: 3).toArray()
        }
        XCTAssertEqual(values, [0, .max])
        XCTAssertEqual(try latest.serializedData(), max)
    }

    func testClockSurfacesTransportStatus() throws {
        try withTelemetry(.init(status: .init(code: .unavailable))) {
            XCTAssertThrowsError(try $0.unixEpochTime.toBlocking(timeout: 3).toArray()) {
                XCTAssertEqual(($0 as? GRPCStatus)?.code, .unavailable)
            }
        }
    }

    func testPressurePreservesUnitsAndTemperatureSign() throws {
        let reply = Mavsdk_Rpc_Telemetry_ScaledPressureResponse.with {
            $0.scaledPressure.timestampUs = .max
            $0.scaledPressure.absolutePressureHpa = 1013.25
            $0.scaledPressure.differentialPressureHpa = -0.5
            $0.scaledPressure.temperatureDeg = -5
        }
        let values = try withTelemetry(.init(pressures: [reply])) {
            try $0.scaledPressure.toBlocking(timeout: 3).toArray()
        }
        let value = try XCTUnwrap(values.first)
        XCTAssertEqual(value.timestampUs, .max)
        XCTAssertEqual(value.absolutePressureHpa, 1013.25)
        XCTAssertEqual(value.differentialPressureHpa, -0.5)
        XCTAssertEqual(value.temperatureDeg, -5)
    }

    func testMissingPressureIsNotReportedAsZero() throws {
        try withTelemetry(.init(pressures: [.init()])) {
            XCTAssertThrowsError(try $0.scaledPressure.toBlocking(timeout: 3).toArray()) {
                XCTAssertEqual(($0 as? Telemetry.RuntimeTelemetryError)?.description, "Missing scaled pressure payload")
            }
        }
    }

    func testAltitudeUsesIndependentV4WireAndKeepsUnknownDistinctFromZero() throws {
        // Altitude field 2 is MSL=123.5, field 5 is NaN, field 7 is a full-width timestamp.
        let wire = Data([10, 21, 21, 0, 0, 247, 66, 45, 0, 0, 192, 127, 56] +
                        [UInt8](repeating: 255, count: 9) + [1])
        let reply = try Mavsdk_Rpc_Telemetry_AltitudeResponse(serializedData: wire)
        let values = try withTelemetry(.init(altitudes: [reply])) {
            try $0.altitude.toBlocking(timeout: 3).toArray()
        }
        let sample = try XCTUnwrap(values.first)
        XCTAssertEqual(sample.meanSeaLevelM, 123.5)
        XCTAssertEqual(sample.relativeM, 0)
        XCTAssertNil(sample.terrainM)
        XCTAssertEqual(sample.timestampUs, .max)
        XCTAssertEqual(try reply.serializedData(), wire)
        XCTAssertTrue(try Mavsdk_Rpc_Telemetry_AltitudeResponse(jsonUTF8Data: reply.jsonUTF8Data()).altitude.altitudeTerrainM.isNaN)
    }

    func testAltitudeMissingAndUnavailableAreDistinct() throws {
        try withTelemetry(.init(altitudes: [.init()])) {
            XCTAssertThrowsError(try $0.altitude.toBlocking(timeout: 3).toArray()) {
                XCTAssertEqual(($0 as? Telemetry.RuntimeTelemetryError)?.description, "Missing altitude payload")
            }
        }
        try withTelemetry(.init(status: .init(code: .unimplemented))) {
            XCTAssertThrowsError(try $0.altitude.toBlocking(timeout: 3).toArray()) {
                XCTAssertEqual(($0 as? GRPCStatus)?.code, .unimplemented)
            }
        }
    }

    private func homeFixture() throws -> Mavsdk_Rpc_Telemetry_HomeResponse {
        // Hand-encoded from the v4 nested tag layout, not the Swift encoder.
        let bytes: [UInt8] = [10, 74, 8, 129, 128, 128, 128, 128, 128, 128, 16, 17, 0, 0, 0, 0, 0, 0, 41, 64, 25, 0, 0, 0, 0, 0, 160, 70, 192, 37, 0, 0, 251, 66, 45, 0, 0, 136, 64, 53, 0, 0, 32, 64, 61, 0, 0, 112, 192, 69, 0, 0, 0, 63, 74, 5, 13, 0, 0, 128, 63, 85, 0, 0, 240, 64, 93, 0, 0, 8, 65, 101, 0, 0, 24, 193]
        return try Mavsdk_Rpc_Telemetry_HomeResponse(serializedData: Data(bytes))
    }

    func testLegacyHomeProjectsCorrectFieldsFromNewWireTypes() throws {
        let values = try withTelemetry(.init(homes: [try homeFixture()])) {
            try $0.home.toBlocking(timeout: 3).toArray()
        }
        XCTAssertEqual(values, [Telemetry.Position(latitudeDeg: 12.5, longitudeDeg: -45.25,
                                                   absoluteAltitudeM: 125.5, relativeAltitudeM: 4.25)])
    }

    func testTypedHomeKeepsTimestampAndAllAdditionalFields() throws {
        let values = try withTelemetry(.init(homes: [try homeFixture()])) {
            try $0.homePosition.toBlocking(timeout: 3).toArray()
        }
        let value = try XCTUnwrap(values.first)
        XCTAssertEqual(value.timestampUs, 9_007_199_254_740_993)
        XCTAssertEqual(value.localNorthM, 2.5)
        XCTAssertEqual(value.localEastM, -3.75)
        XCTAssertEqual(value.localDownM, 0.5)
        XCTAssertEqual(value.surfaceOrientation?.w, 1)
        XCTAssertEqual(value.surfaceOrientation?.x, 0)
        XCTAssertEqual(value.approachNorthM, 7.5)
        XCTAssertEqual(value.approachEastM, 8.5)
        XCTAssertEqual(value.approachDownM, -9.5)
    }

    func testHomeDistinguishesAbsentAndExplicitlyEmptySamples() throws {
        try withTelemetry(.init(homes: [.init()])) {
            XCTAssertThrowsError(try $0.homePosition.toBlocking(timeout: 3).toArray()) {
                XCTAssertEqual(($0 as? Telemetry.RuntimeTelemetryError)?.description, "Missing home position payload")
            }
        }
        let explicit = try Mavsdk_Rpc_Telemetry_HomeResponse(serializedData: Data([10, 0]))
        let values = try withTelemetry(.init(homes: [explicit])) {
            try $0.homePosition.toBlocking(timeout: 3).toArray()
        }
        XCTAssertEqual(values.first?.timestampUs, 0)
        XCTAssertNil(values.first?.surfaceOrientation)
    }

}
