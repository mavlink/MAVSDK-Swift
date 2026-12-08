import Foundation
import GRPC
import NIO
import RxBlocking
import RxSwift
import XCTest
@testable import Mavsdk

private final class LogObserverFixture: Mavsdk_Rpc_LogStreaming_LogStreamingServiceProvider {
    typealias Reply = Mavsdk_Rpc_LogStreaming_LogStreamingRawResponse
    let interceptors: Mavsdk_Rpc_LogStreaming_LogStreamingServiceServerInterceptorFactoryProtocol? = nil
    let replies: [Reply]
    let status: GRPCStatus
    let onClientClose: (() -> Void)?

    init(replies: [Reply], status: GRPCStatus, onClientClose: (() -> Void)?) {
        self.replies = replies
        self.status = status
        self.onClientClose = onClientClose
    }

    func startLogStreaming(request: Mavsdk_Rpc_LogStreaming_StartLogStreamingRequest, context: StatusOnlyCallContext)
        -> EventLoopFuture<Mavsdk_Rpc_LogStreaming_StartLogStreamingResponse> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }

    func stopLogStreaming(request: Mavsdk_Rpc_LogStreaming_StopLogStreamingRequest, context: StatusOnlyCallContext)
        -> EventLoopFuture<Mavsdk_Rpc_LogStreaming_StopLogStreamingResponse> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }

    func subscribeLogStreamingRaw(request: Mavsdk_Rpc_LogStreaming_SubscribeLogStreamingRawRequest,
                                  context: StreamingResponseCallContext<Reply>) -> EventLoopFuture<GRPCStatus> {
        let sent = replies.reduce(context.eventLoop.makeSucceededFuture(())) { chain, reply in
            chain.flatMap { context.sendResponse(reply) }
        }
        guard let onClientClose else { return sent.map { self.status } }
        // Leave the synthetic response stream open; the test must close it from the client.
        context.closeFuture.whenComplete { _ in onClientClose() }
        return sent.flatMap { context.closeFuture.map { .ok } }
    }
}

final class LogStreamingV4Tests: XCTestCase {
    private func chunk(_ string: String) -> LogObserverFixture.Reply {
        .with { $0.loggingRaw = .with { $0.dataBase64 = string } }
    }

    private func withObserver<T>(_ replies: [LogObserverFixture.Reply],
                                 status: GRPCStatus = .ok,
                                 onClientClose: (() -> Void)? = nil,
                                 publicInitializer: Bool = false,
                                 _ work: (LogStreaming) throws -> T) throws -> T {
        let fixture = LogObserverFixture(replies: replies, status: status, onClientClose: onClientClose)
        let group = MultiThreadedEventLoopGroup(numberOfThreads: 2)
        defer { try? group.syncShutdownGracefully() }
        let server = try Server.insecure(group: group).withServiceProviders([fixture]).bind(host: "127.0.0.1", port: 0).wait()
        defer {
            // Drain accepted child channels before the listener event loop shuts down.
            let shutdown = server.initiateGracefulShutdown()
            let drained = DispatchSemaphore(value: 0)
            shutdown.whenComplete { _ in drained.signal() }
            if drained.wait(timeout: .now() + 3) == .timedOut {
                XCTFail("Loopback fixture did not shut down gracefully")
                _ = try? server.close().wait()
            }
        }
        let port = try XCTUnwrap(server.channel.localAddress?.port)
        let scheduler = ConcurrentDispatchQueueScheduler(qos: .default)
        if publicInitializer {
            return try work(LogStreaming(address: "127.0.0.1", port: Int32(port), scheduler: scheduler))
        }
        let channel = ClientConnection.insecure(group: group).connect(host: "127.0.0.1", port: port)
        defer { _ = try? channel.close().wait() }
        return try work(LogStreaming(channel: channel, scheduler: scheduler))
    }

    func testBinaryChunksAndExplicitEmptyChunkSurviveInOrder() throws {
        // Fixed standard base64 representations, not computed using the Swift encoder.
        let result = try withObserver([chunk("AAH+/w=="), chunk(""), chunk("YWJj")], publicInitializer: true) {
            try $0.chunks().toBlocking(timeout: 3).toArray()
        }
        XCTAssertEqual(result, [Data([0, 1, 254, 255]), Data(), Data([97, 98, 99])])
    }

    func testInvalidBase64FailsRatherThanEnteringTheLog() throws {
        try withObserver([chunk("YWJj"), chunk("Y?=="), chunk("YWJj")]) {
            let result = try $0.chunks().materialize().toBlocking(timeout: 3).toArray()
            XCTAssertEqual(result.compactMap(\.element), [Data([97, 98, 99])])
            XCTAssertEqual(result.compactMap(\.error).first as? LogStreaming.StreamError, .invalidBase64)
        }
    }

    func testMissingPayloadIsNotAnEmptyChunk() throws {
        try withObserver([.init()]) {
            XCTAssertThrowsError(try $0.chunks().toBlocking(timeout: 3).single()) {
                XCTAssertEqual($0 as? LogStreaming.StreamError, .missingPayload)
            }
        }
    }

    func testEmptyStreamCompletesWithoutInventingBytes() throws {
        try withObserver([]) {
            XCTAssertEqual(try $0.chunks().toBlocking(timeout: 3).toArray(), [])
        }
    }

    func testTerminalUnavailableRemainsATransportErrorAfterReadingBytes() throws {
        try withObserver([chunk("AA==")], status: .init(code: .unavailable, message: "fixture ended")) {
            let result = try $0.chunks().materialize().toBlocking(timeout: 3).toArray()
            XCTAssertEqual(result.compactMap(\.element), [Data([0])])
            let status = try XCTUnwrap(result.compactMap(\.error).first as? GRPCStatus)
            XCTAssertEqual(status.code, .unavailable)
            XCTAssertEqual(status.message, "fixture ended")
        }
    }

    func testDisposalClosesTheOpenServerStream() throws {
        let closed = expectation(description: "fixture stream closed by subscriber")
        try withObserver([chunk("AA==")], onClientClose: { closed.fulfill() }) {
            // take(1) must dispose without waiting for the fixture to send a final status.
            XCTAssertEqual(try $0.chunks().take(1).toBlocking(timeout: 3).single(), Data([0]))
            wait(for: [closed], timeout: 3)
        }
    }
}
