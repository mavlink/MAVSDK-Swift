import Foundation
import GRPC
import NIO
import RxBlocking
import RxSwift
import XCTest
@testable import Mavsdk

private final class GeofenceEnvelopeFixture: Mavsdk_Rpc_Geofence_GeofenceServiceProvider {
    var interceptors: Mavsdk_Rpc_Geofence_GeofenceServiceServerInterceptorFactoryProtocol? { nil }
    private let body: Data
    init(body: Data) { self.body = body }

    func uploadGeofence(request: Mavsdk_Rpc_Geofence_UploadGeofenceRequest, context: StatusOnlyCallContext)
        -> EventLoopFuture<Mavsdk_Rpc_Geofence_UploadGeofenceResponse> {
        do {
            XCTAssertEqual(try request.serializedData(), body)
            return context.eventLoop.makeSucceededFuture(.with { $0.geofenceResult.result = .success })
        } catch { return context.eventLoop.makeFailedFuture(error) }
    }

    func clearGeofence(request: Mavsdk_Rpc_Geofence_ClearGeofenceRequest, context: StatusOnlyCallContext)
        -> EventLoopFuture<Mavsdk_Rpc_Geofence_ClearGeofenceResponse> {
        XCTFail("An upload must never dispatch a clear command.")
        return context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
}

final class GeofenceV4EnvelopeTests: XCTestCase {
    private func withLoopback(_ action: (Geofence) throws -> Void) throws {
        // Encoded independently using the pinned official v4.4 protobuf descriptor.
        let wire = try XCTUnwrap(Data(base64Encoded: "ClsKPAoSCQAAAAAAAPA/EQAAAAAAAABAChIJAAAAAAAA8D8R1XjpJjEIAEAKEgmq8dJNYhDwPxHVeOkmMQgAQBIbChIJ1XjpJjEI8D8RoBov3SQGAEAVAAACQhgB"))
        let group = MultiThreadedEventLoopGroup(numberOfThreads: 2)
        defer { try? group.syncShutdownGracefully() }
        let server = try Server.insecure(group: group).withServiceProviders([GeofenceEnvelopeFixture(body: wire)])
            .bind(host: "127.0.0.1", port: 0).wait()
        defer { _ = try? server.close().wait() }
        let port = try XCTUnwrap(server.channel.localAddress?.port)
        let channel = ClientConnection.insecure(group: group).connect(host: "127.0.0.1", port: port)
        defer { _ = try? channel.close().wait() }
        try action(.init(service: .init(channel: channel), scheduler: MainScheduler.instance, eventLoopGroup: group))
    }

    func testMixedGeofenceMatchesOfficialV4WireEnvelope() throws {
        let polygon = Geofence.Polygon(points: [
            .init(latitudeDeg: 1, longitudeDeg: 2), .init(latitudeDeg: 1, longitudeDeg: 2.004),
            .init(latitudeDeg: 1.004, longitudeDeg: 2.004)
        ], fenceType: .inclusion)
        let circle = Geofence.Circle(center: .init(latitudeDeg: 1.002, longitudeDeg: 2.003), radiusM: 32.5, fenceType: .exclusion)
        try withLoopback { client in
            _ = try client.uploadGeofence(polygons: [polygon], circles: [circle])
                .asObservable().toBlocking(timeout: 3).toArray()
        }
    }

    func testInvalidAndEmptyDoNotReachTheServer() throws {
        try withLoopback { client in
            XCTAssertThrowsError(try client.uploadGeofence(polygons: []).asObservable().toBlocking(timeout: 3).toArray()) {
                XCTAssertEqual(($0 as? Geofence.RuntimeGeofenceError)?.description, "An empty geofence is not an upload.")
            }
            let circle = Geofence.Circle(center: .init(latitudeDeg: 0, longitudeDeg: 0), radiusM: .nan, fenceType: .exclusion)
            XCTAssertThrowsError(try client.uploadGeofence(polygons: [], circles: [circle]).asObservable().toBlocking(timeout: 3).toArray()) {
                XCTAssertEqual(($0 as? Geofence.RuntimeGeofenceError)?.description, "Invalid geofence geometry or type.")
            }
        }
    }
}
