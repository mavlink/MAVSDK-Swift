import GRPC
import NIO
import RxBlocking
import RxSwift
import XCTest
@testable import Mavsdk

private final class V4AttitudeRateFixture: CallHandlerProvider {
    let expected: Substring
    let rate: Double
    let respond: Bool
    var serviceName: Substring { "mavsdk.rpc.telemetry.TelemetryService" }

    init(_ name: Substring, rate: Double, respond: Bool) {
        self.expected = name
        self.rate = rate
        self.respond = respond
    }

    func handle(method name: Substring, context: CallHandlerContext) -> GRPCServerHandlerProtocol? {
        guard name == expected else { return nil }
        return UnaryServerHandler(
            context: context,
            requestDeserializer: ProtobufDeserializer<Mavsdk_Rpc_Telemetry_SetRateAttitudeRequest>(),
            responseSerializer: ProtobufSerializer<Mavsdk_Rpc_Telemetry_SetRateAttitudeResponse>(),
            interceptors: [],
            userFunction: { request, call in
                XCTAssertEqual(request.rateHz, self.rate)
                var reply = Mavsdk_Rpc_Telemetry_SetRateAttitudeResponse()
                if self.respond { reply.telemetryResult.result = .success }
                return call.eventLoop.makeSucceededFuture(reply)
            }
        )
    }
}

final class AttitudeRateV4RouteTests: XCTestCase {
    private func verify(_ route: Substring, rate: Double, respond: Bool = true,
                        operation: (Telemetry) throws -> Void) throws {
        let group = MultiThreadedEventLoopGroup(numberOfThreads: 2)
        defer { try? group.syncShutdownGracefully() }
        let provider = V4AttitudeRateFixture(route, rate: rate, respond: respond)
        let server = try Server.insecure(group: group).withServiceProviders([provider])
            .bind(host: "127.0.0.1", port: 0).wait()
        defer { _ = try? server.close().wait() }
        let port = try XCTUnwrap(server.channel.localAddress?.port)
        let channel = ClientConnection.insecure(group: group).connect(host: "127.0.0.1", port: port)
        defer { _ = try? channel.close().wait() }
        let client = Telemetry(service: .init(channel: channel), scheduler: MainScheduler.instance, eventLoopGroup: group)
        try operation(client)
    }

    func testLegacyCallUsesNativeQuaternionRoute() throws {
        try verify("SetRateAttitudeQuaternion", rate: 7.5) {
            _ = try $0.setRateAttitude(rateHz: 7.5).asObservable().toBlocking(timeout: 3).toArray()
        }
    }

    func testEulerCallUsesItsOwnNativeRoute() throws {
        try verify("SetRateAttitudeEuler", rate: 3.25) {
            _ = try $0.setRateAttitudeEuler(rateHz: 3.25).asObservable().toBlocking(timeout: 3).toArray()
        }
    }

    func testMissingAttitudeRateResultIsAnError() throws {
        try verify("SetRateAttitudeQuaternion", rate: 5, respond: false) { client in
            XCTAssertThrowsError(try client.setRateAttitudeQuaternion(rateHz: 5)
                .asObservable().toBlocking(timeout: 3).toArray()) {
                XCTAssertEqual(($0 as? Telemetry.TelemetryError)?.description, "Missing attitude rate result")
            }
        }
    }
}
