import Foundation
import GRPC
import NIO
import RxBlocking
import RxSwift
import XCTest
@testable import Mavsdk

typealias MetadataReply = Mavsdk_Rpc_ComponentMetadata_GetMetadataResponse
typealias MetadataEvent = Mavsdk_Rpc_ComponentMetadata_MetadataAvailableResponse

final class MetadataFixture: Mavsdk_Rpc_ComponentMetadata_ComponentMetadataServiceProvider {
    let interceptors: Mavsdk_Rpc_ComponentMetadata_ComponentMetadataServiceServerInterceptorFactoryProtocol? = nil
    let reply: MetadataReply
    let events: [MetadataEvent]
    let status: GRPCStatus

    init(reply: MetadataReply, events: [MetadataEvent], status: GRPCStatus) {
        self.reply = reply
        self.events = events
        self.status = status
    }

    func getMetadata(request: Mavsdk_Rpc_ComponentMetadata_GetMetadataRequest, context: StatusOnlyCallContext) -> EventLoopFuture<MetadataReply> {
        guard request.compid == .max, request.metadataType.rawValue == 1 else {
            return context.eventLoop.makeFailedFuture(GRPCStatus(code: .invalidArgument))
        }
        return context.eventLoop.makeSucceededFuture(reply)
    }

    func subscribeMetadataAvailable(request: Mavsdk_Rpc_ComponentMetadata_SubscribeMetadataAvailableRequest, context: StreamingResponseCallContext<MetadataEvent>) -> EventLoopFuture<GRPCStatus> {
        events.reduce(context.eventLoop.makeSucceededFuture(())) { prior, event in
            prior.flatMap { context.sendResponse(event) }
        }.map { self.status }
    }

    func requestComponent(request: Mavsdk_Rpc_ComponentMetadata_RequestComponentRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_ComponentMetadata_RequestComponentResponse> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }

    func requestAutopilotComponent(request: Mavsdk_Rpc_ComponentMetadata_RequestAutopilotComponentRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_ComponentMetadata_RequestAutopilotComponentResponse> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
}

final class ComponentMetadataV4Tests: XCTestCase {
    private func withMetadata<T>(
        reply: MetadataReply = .init(), events: [MetadataEvent] = [], status: GRPCStatus = .ok,
        _ run: (ComponentMetadata) throws -> T
    ) throws -> T {
        let group = MultiThreadedEventLoopGroup(numberOfThreads: 2)
        defer { try? group.syncShutdownGracefully() }
        let server = try Server.insecure(group: group)
            .withServiceProviders([MetadataFixture(reply: reply, events: events, status: status)])
            .bind(host: "127.0.0.1", port: 0).wait()
        defer { _ = try? server.close().wait() }
        let port = try XCTUnwrap(server.channel.localAddress?.port)
        let channel = ClientConnection.insecure(group: group).connect(host: "127.0.0.1", port: port)
        defer { _ = try? channel.close().wait() }
        return try run(ComponentMetadata(channel: channel,
                                         scheduler: ConcurrentDispatchQueueScheduler(qos: .default),
                                         group: group))
    }

    func testLegacyFloatMetadataStreamReportsRemovedService() throws {
        let group = MultiThreadedEventLoopGroup(numberOfThreads: 2)
        defer { try? group.syncShutdownGracefully() }
        let server = try Server.insecure(group: group)
            .withServiceProviders([MetadataFixture(reply: .init(), events: [], status: .ok)])
            .bind(host: "127.0.0.1", port: 0).wait()
        defer { _ = try? server.close().wait() }
        let port = try XCTUnwrap(server.channel.localAddress?.port)
        let channel = ClientConnection.insecure(group: group).connect(host: "127.0.0.1", port: port)
        defer { _ = try? channel.close().wait() }
        let legacy = ComponentInformation(service: .init(channel: channel),
            scheduler: ConcurrentDispatchQueueScheduler(qos: .default), eventLoopGroup: group)
        XCTAssertThrowsError(try legacy.floatParam.toBlocking(timeout: 2).toArray()) {
            XCTAssertEqual(($0 as? LegacyRPCUnavailable)?.api, "ComponentInformation.floatParam")
        }
    }

    private func read(_ metadata: ComponentMetadata) throws -> String {
        try metadata.getMetadata(componentID: .max, kind: .parameters).toBlocking(timeout: 3).single()
    }

    func testIndependentV4MetadataWireFixture() throws {
        // Explicit present result success (0), followed by a metadata message with JSON "{}".
        let wire = Data([0x0a, 0, 0x12, 4, 0x0a, 2, 0x7b, 0x7d])
        let reply = try MetadataReply(serializedData: wire)
        XCTAssertEqual(try withMetadata(reply: reply, read), "{}")
        XCTAssertEqual(try reply.serializedData(), wire)
        XCTAssertEqual(try MetadataReply(jsonUTF8Data: reply.jsonUTF8Data()), reply)
    }

    func testAbsentZeroValuedResultIsNotSuccess() throws {
        let reply = MetadataReply.with { $0.response.jsonMetadata = "{}" }
        XCTAssertThrowsError(try withMetadata(reply: reply, read)) {
            XCTAssertEqual($0 as? ComponentMetadata.MetadataError, .missingResult)
        }
    }

    func testSuccessfulReplyRequiresPayloadButAllowsExplicitEmptyJSON() throws {
        let noPayload = MetadataReply.with { $0.componentMetadataResult = .init() }
        XCTAssertThrowsError(try withMetadata(reply: noPayload, read)) {
            XCTAssertEqual($0 as? ComponentMetadata.MetadataError, .missingPayload)
        }
        var explicitEmpty = noPayload
        explicitEmpty.response = .init()
        XCTAssertEqual(try withMetadata(reply: explicitEmpty, read), "")
    }

    func testServerResultCodesAreNotCollapsed() throws {
        for code in [1, 2, 3, 4, 5, 6, 7, 8, 171] {
            let reply = MetadataReply.with {
                $0.componentMetadataResult.result = .init(rawValue: code)!
                $0.componentMetadataResult.resultStr = "fixture"
            }
            XCTAssertEqual(try MetadataReply(jsonUTF8Data: reply.jsonUTF8Data()), reply)
            XCTAssertThrowsError(try withMetadata(reply: reply, read)) {
                XCTAssertEqual($0 as? ComponentMetadata.MetadataError, .serverResult(code: code, description: "fixture"))
            }
        }
    }

    func testTransportFailureRemainsDistinctFromMetadataError() throws {
        try withMetadata { metadata in
            XCTAssertThrowsError(try metadata.getMetadata(componentID: 1, kind: .parameters).toBlocking(timeout: 3).single()) {
                XCTAssertEqual(($0 as? GRPCStatus)?.code, .invalidArgument)
            }
        }
    }

    func testStreamPreservesOrderUnknownTypeAndEmptyCompletionNotice() throws {
        // Independently encoded events: component 1, event type 2, JSON "{}";
        // then future type 91; then explicit nested message with default kind.
        let bytes: [[UInt8]] = [[10, 8, 8, 1, 16, 2, 26, 2, 123, 125],
                                [10, 4, 8, 1, 16, 91],
                                [10, 2, 8, 1]]
        let replies = try bytes.map { try MetadataEvent(serializedData: Data($0)) }
        for (value, expected) in zip(replies, bytes) {
            XCTAssertEqual(try value.serializedData(), Data(expected))
            XCTAssertEqual(try MetadataEvent(jsonUTF8Data: value.jsonUTF8Data()), value)
        }
        let updates = try withMetadata(events: replies) {
            try $0.metadataAvailable().toBlocking(timeout: 3).toArray()
        }
        XCTAssertEqual(updates.map(\.componentID), [1, 1, 1])
        XCTAssertEqual(updates.map(\.kind), [.events, .init(rawValue: 91), .allCompleted])
        XCTAssertEqual(updates.map(\.json), ["{}", "", ""])
    }

    func testStreamRejectsMissingMessageAndSurfacesTransportFailure() throws {
        try withMetadata(events: [.init()]) {
            XCTAssertThrowsError(try $0.metadataAvailable().toBlocking(timeout: 3).toArray()) {
                XCTAssertEqual($0 as? ComponentMetadata.MetadataError, .missingPayload)
            }
        }
        try withMetadata(status: .init(code: .unavailable)) {
            XCTAssertThrowsError(try $0.metadataAvailable().toBlocking(timeout: 3).toArray()) {
                XCTAssertEqual(($0 as? GRPCStatus)?.code, .unavailable)
            }
        }
    }

    func testOwnedConnectionCanBeReleasedWithoutConnecting() {
        weak var observed: ComponentMetadata?
        do {
            let metadata = ComponentMetadata(address: "127.0.0.1", port: 1)
            observed = metadata
            XCTAssertNotNil(observed)
        }
        XCTAssertNil(observed)
    }
}
