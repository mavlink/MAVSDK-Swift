import Foundation
import GRPC
import NIO
import RxBlocking
import RxSwift
import XCTest
@testable import Mavsdk

final class ConnectionFixture: Mavsdk_Rpc_Core_CoreServiceProvider {
    enum Script { case ordered, empty, missing, disconnect, acknowledgeTimeout, rejectTimeout }
    let script: Script
    let interceptors: Mavsdk_Rpc_Core_CoreServiceServerInterceptorFactoryProtocol? = nil
    init(_ script: Script) { self.script = script }

    func subscribeConnectionState(
        request: Mavsdk_Rpc_Core_SubscribeConnectionStateRequest,
        context: StreamingResponseCallContext<Mavsdk_Rpc_Core_ConnectionStateResponse>
    ) -> EventLoopFuture<GRPCStatus> {
        switch script {
        case .empty:
            return context.eventLoop.makeSucceededFuture(.ok)
        case .missing:
            return context.sendResponse(.init()).map { .ok }
        case .disconnect, .acknowledgeTimeout, .rejectTimeout:
            return context.eventLoop.makeSucceededFuture(.init(code: .unavailable, message: "fixture closed"))
        case .ordered:
            var connected = Mavsdk_Rpc_Core_ConnectionStateResponse()
            connected.connectionState.isConnected = true
            var disconnected = Mavsdk_Rpc_Core_ConnectionStateResponse()
            disconnected.connectionState = .init()
            return context.sendResponse(connected).flatMap {
                context.sendResponse(disconnected)
            }.flatMap {
                context.sendResponse(connected)
            }.map { .ok }
        }
    }

    func setMavlinkTimeout(request: Mavsdk_Rpc_Core_SetMavlinkTimeoutRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_Core_SetMavlinkTimeoutResponse> {
        switch script {
        case .acknowledgeTimeout where request.timeoutS == 1.25:
            return context.eventLoop.makeSucceededFuture(.init())
        case .acknowledgeTimeout:
            return context.eventLoop.makeFailedFuture(GRPCStatus(code: .invalidArgument))
        case .rejectTimeout:
            return context.eventLoop.makeFailedFuture(GRPCStatus(code: .unavailable, message: "fixture cannot acknowledge"))
        default:
            return unsupported(context)
        }
    }
    func feedHeartbeatWatchdog(request: Mavsdk_Rpc_Core_FeedHeartbeatWatchdogRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_Core_FeedHeartbeatWatchdogResponse> {
        unsupported(context)
    }
    func setHeartbeatWatchdogTimeout(request: Mavsdk_Rpc_Core_SetHeartbeatWatchdogTimeoutRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_Core_SetHeartbeatWatchdogTimeoutResponse> {
        unsupported(context)
    }
    private func unsupported<Response>(_ context: StatusOnlyCallContext) -> EventLoopFuture<Response> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
}

final class CoreV4LoopbackTests: XCTestCase {
    private func withCore(_ script: ConnectionFixture.Script, _ test: (Core) throws -> Void) throws {
        let group = MultiThreadedEventLoopGroup(numberOfThreads: 2)
        defer { try? group.syncShutdownGracefully() }
        let server = try Server.insecure(group: group)
            .withServiceProviders([ConnectionFixture(script)])
            .bind(host: "127.0.0.1", port: 0).wait()
        defer { _ = try? server.close().wait() }
        let port = try XCTUnwrap(server.channel.localAddress?.port)
        let channel = ClientConnection.insecure(group: group).connect(host: "127.0.0.1", port: port)
        defer { _ = try? channel.close().wait() }
        let core = Core(service: .init(channel: channel), scheduler: SerialDispatchQueueScheduler(qos: .default), eventLoopGroup: group)
        try test(core)
    }

    func testConnectionChangesArriveInOrderAndStreamCompletes() throws {
        try withCore(.ordered) {
            let results = try $0.connectionState.toBlocking(timeout: 3).toArray()
            XCTAssertEqual(results, [.init(isConnected: true), .init(isConnected: false), .init(isConnected: true)])
        }
    }
    func testEmptyStreamCompletesWithoutInventingDisconnectedEvent() throws {
        try withCore(.empty) {
            XCTAssertTrue(try $0.connectionState.toBlocking(timeout: 3).toArray().isEmpty)
        }
    }
    func testMissingPayloadIsNotARealDisconnection() throws {
        try withCore(.missing) {
            XCTAssertThrowsError(try $0.connectionState.toBlocking(timeout: 3).toArray()) {
                XCTAssertTrue($0 is Core.RuntimeCoreError, "unexpected error: \($0)")
            }
        }
    }
    func testTransportFailureSurfacesImmediately() throws {
        try withCore(.disconnect) {
            XCTAssertThrowsError(try $0.connectionState.toBlocking(timeout: 3).toArray()) {
                XCTAssertEqual(($0 as? GRPCStatus)?.code, .unavailable)
            }
        }
    }
    func testTimeoutCompletesOnlyWithMatchingAcknowledgement() throws {
        try withCore(.acknowledgeTimeout) { core in
            XCTAssertNoThrow(try core.setMavlinkTimeout(timeoutS: 1.25).toBlocking(timeout: 3).toArray())
        }
        try withCore(.acknowledgeTimeout) { core in
            XCTAssertThrowsError(try core.setMavlinkTimeout(timeoutS: 9).toBlocking(timeout: 3).toArray()) {
                XCTAssertEqual(($0 as? GRPCStatus)?.code, .invalidArgument)
            }
        }
    }

    func testTimeoutDoesNotHideTransportRejection() throws {
        try withCore(.rejectTimeout) { core in
            XCTAssertThrowsError(try core.setMavlinkTimeout(timeoutS: 1.25).toBlocking(timeout: 3).toArray()) {
                XCTAssertEqual(($0 as? GRPCStatus)?.code, .unavailable)
            }
        }
    }

    func testPinnedWireDistinguishesMissingAndExplicitlyDisconnected() throws {
        typealias Response = Mavsdk_Rpc_Core_ConnectionStateResponse
        // tag 1: connection_state message; nested tag 2: is_connected bool.
        let connected = Data([0x0a, 0x02, 0x10, 0x01])
        let disconnected = Data([0x0a, 0x00])
        let parsed = try Response(serializedData: connected)
        XCTAssertTrue(parsed.hasConnectionState)
        XCTAssertTrue(parsed.connectionState.isConnected)
        XCTAssertEqual(try parsed.serializedData(), connected)
        let explicit = try Response(serializedData: disconnected)
        XCTAssertTrue(explicit.hasConnectionState)
        XCTAssertFalse(explicit.connectionState.isConnected)
        XCTAssertEqual(try explicit.serializedData(), disconnected)
        XCTAssertFalse(try Response(serializedData: Data()).hasConnectionState)
    }
    func testLegacyUnknownConnectionFieldRoundTripsWithoutMaskingV4State() throws {
        typealias State = Mavsdk_Rpc_Core_ConnectionState
        let bytes = Data([0x10, 0x01, 0x08, 0x2a])
        let state = try State(serializedData: bytes)
        XCTAssertTrue(state.isConnected)
        XCTAssertEqual(try state.serializedData(), bytes)
        XCTAssertEqual(Core.ConnectionState(isConnected: true).rpcConnectionState.isConnected, state.isConnected)
    }
}
