import Foundation
import GRPC
import NIO
import RxBlocking
import RxSwift
import XCTest
@testable import Mavsdk

private final class GeofenceV4ReadbackFixture: CallHandlerProvider {
    var serviceName: Substring { "mavsdk.rpc.geofence.GeofenceService" }
    let reply: Mavsdk_Rpc_Geofence_DownloadGeofenceResponse

    init(_ reply: Mavsdk_Rpc_Geofence_DownloadGeofenceResponse) { self.reply = reply }

    func handle(method name: Substring, context: CallHandlerContext) -> GRPCServerHandlerProtocol? {
        guard name == "DownloadGeofence" else { return nil }
        return UnaryServerHandler(
            context: context,
            requestDeserializer: ProtobufDeserializer<Mavsdk_Rpc_Geofence_DownloadGeofenceRequest>(),
            responseSerializer: ProtobufSerializer<Mavsdk_Rpc_Geofence_DownloadGeofenceResponse>(),
            interceptors: [],
            userFunction: { _, call in call.eventLoop.makeSucceededFuture(self.reply) }
        )
    }
}

final class GeofenceV4ReadbackTests: XCTestCase {
    private func withLoopback(_ reply: Mavsdk_Rpc_Geofence_DownloadGeofenceResponse, _ run: (Geofence) throws -> Void) throws {
        let group = MultiThreadedEventLoopGroup(numberOfThreads: 2)
        defer { try? group.syncShutdownGracefully() }
        let server = try Server.insecure(group: group).withServiceProviders([GeofenceV4ReadbackFixture(reply)])
            .bind(host: "127.0.0.1", port: 0).wait()
        defer { _ = try? server.close().wait() }
        let port = try XCTUnwrap(server.channel.localAddress?.port)
        let channel = ClientConnection.insecure(group: group).connect(host: "127.0.0.1", port: port)
        defer { _ = try? channel.close().wait() }
        try run(.init(service: .init(channel: channel), scheduler: MainScheduler.instance, eventLoopGroup: group))
    }

    func testV4ReadbackRetainsPolygonAndCircleFromIndependentFixture() throws {
        let bytes = try XCTUnwrap(Data(base64Encoded: "CgIIARJbCjwKEgkAAAAAAADwPxEAAAAAAAAAQAoSCQAAAAAAAPA/EdV46SYxCABAChIJqvHSTWIQ8D8R1XjpJjEIAEASGwoSCdV46SYxCPA/EaAaL90kBgBAFQAAAkIYAQ=="))
        let reply = try Mavsdk_Rpc_Geofence_DownloadGeofenceResponse(serializedData: bytes)
        XCTAssertEqual(try reply.serializedData(), bytes)
        try withLoopback(reply) { sdk in
            let result = try sdk.downloadGeofence().toBlocking(timeout: 3).single()
            XCTAssertEqual(result.polygons.count, 1)
            XCTAssertEqual(result.polygons.first?.points.count, 3)
            XCTAssertEqual(result.polygons.first?.fenceType, .inclusion)
            XCTAssertEqual(result.circles, [
                .init(center: .init(latitudeDeg: 1.002, longitudeDeg: 2.003),
                      radiusM: 32.5, fenceType: .exclusion)
            ])
        }
    }

    func testExplicitEmptyReadbackIsNotTheSameAsMissingBoundaries() throws {
        let success = Mavsdk_Rpc_Geofence_GeofenceResult.with { $0.result = .success }
        try withLoopback(.with { $0.geofenceResult = success; $0.geofenceData = .init() }) { sdk in
            let result = try sdk.downloadGeofence().toBlocking(timeout: 3).single()
            XCTAssertTrue(result.polygons.isEmpty && result.circles.isEmpty)
        }
        try withLoopback(.with { $0.geofenceResult = success }) { sdk in
            XCTAssertThrowsError(try sdk.downloadGeofence().toBlocking(timeout: 3).single()) {
                XCTAssertEqual(($0 as? Geofence.RuntimeGeofenceError)?.description, "Missing downloaded boundaries.")
            }
        }
    }
}
