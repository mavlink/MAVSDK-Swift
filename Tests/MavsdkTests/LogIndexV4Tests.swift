import Foundation
import GRPC
import NIO
import RxBlocking
import RxSwift
import XCTest
@testable import Mavsdk

typealias ProgressReply = Mavsdk_Rpc_LogFiles_DownloadLogFileResponse

final class LogIndexProvider: Mavsdk_Rpc_LogFiles_LogFilesServiceProvider {
    let interceptors: Mavsdk_Rpc_LogFiles_LogFilesServiceServerInterceptorFactoryProtocol? = nil
    let reply: Result<Mavsdk_Rpc_LogFiles_GetEntriesResponse, GRPCStatus>

    let events: [ProgressReply]
    let status: GRPCStatus

    init(_ reply: Result<Mavsdk_Rpc_LogFiles_GetEntriesResponse, GRPCStatus>, events: [ProgressReply] = [], status: GRPCStatus = .ok) {
        self.reply = reply
        self.events = events
        self.status = status
    }

    func getEntries(request: Mavsdk_Rpc_LogFiles_GetEntriesRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_LogFiles_GetEntriesResponse> {
        switch reply {
        case .success(let value): return context.eventLoop.makeSucceededFuture(value)
        case .failure(let status): return context.eventLoop.makeFailedFuture(status)
        }
    }
    // Synthetic replies only. The fixture never reads or writes files.
    func subscribeDownloadLogFile(request: Mavsdk_Rpc_LogFiles_SubscribeDownloadLogFileRequest, context: StreamingResponseCallContext<Mavsdk_Rpc_LogFiles_DownloadLogFileResponse>) -> EventLoopFuture<GRPCStatus> {
        guard request.entry.id == 7, request.path == "fixture.log" else {
            return context.eventLoop.makeSucceededFuture(.init(code: .invalidArgument))
        }
        return events.reduce(context.eventLoop.makeSucceededFuture(())) { previous, reply in
            previous.flatMap { context.sendResponse(reply) }
        }.map { self.status }
    }
    func cancelDownloadLogFile(request: Mavsdk_Rpc_LogFiles_CancelDownloadLogFileRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_LogFiles_CancelDownloadLogFileResponse> {
        context.eventLoop.makeSucceededFuture(.with { $0.logFilesResult.result = .success })
    }
    func eraseAllLogFiles(request: Mavsdk_Rpc_LogFiles_EraseAllLogFilesRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_LogFiles_EraseAllLogFilesResponse> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
}

final class LogIndexV4Tests: XCTestCase {
    private typealias Reply = Mavsdk_Rpc_LogFiles_GetEntriesResponse

    private func withPlugin<T>(_ provider: LogIndexProvider, _ run: (LogFiles) throws -> T) throws -> T {
        let group = MultiThreadedEventLoopGroup(numberOfThreads: 2)
        defer { try? group.syncShutdownGracefully() }
        let server = try Server.insecure(group: group)
            .withServiceProviders([provider])
            .bind(host: "127.0.0.1", port: 0).wait()
        defer { _ = try? server.close().wait() }
        let port = try XCTUnwrap(server.channel.localAddress?.port)
        let channel = ClientConnection.insecure(group: group).connect(host: "127.0.0.1", port: port)
        defer { _ = try? channel.close().wait() }
        let service = Mavsdk_Rpc_LogFiles_LogFilesServiceClient(channel: channel)
        let plugin = LogFiles(service: service, scheduler: ConcurrentDispatchQueueScheduler(qos: .default), eventLoopGroup: group)
        return try run(plugin)
    }

    private func checkIndex(_ reply: Result<Reply, GRPCStatus>) throws -> [LogFiles.Entry] {
        try withPlugin(LogIndexProvider(reply)) { try $0.getEntries().toBlocking(timeout: 3).single() }
    }

    func testV4LogIndexPreservesOrderAndUnsignedWidths() throws {
        // v4.3.0 schema: result = 1; repeated entry = 2; entry id/date/size = 1/2/3.
        let date = "2026-01-01T00:00:00Z"
        let wire = Data([0x0a, 2, 8, 1, 0x12, 30, 8, 7, 0x12, 20] + Array(date.utf8) +
                        [0x18, 0xff, 0xff, 0xff, 0xff, 0x0f, 0x12, 2, 8, 1])
        let reply = try Reply(serializedData: wire)
        let expected = [
            LogFiles.Entry(id: 7, date: date, sizeBytes: .max),
            LogFiles.Entry(id: 1, date: "", sizeBytes: 0),
        ]
        XCTAssertEqual(try checkIndex(.success(reply)), expected)
        XCTAssertEqual(expected.map(\.rpcEntry), reply.entries)
        XCTAssertEqual(try reply.serializedData(), wire)
        XCTAssertEqual(try Reply(jsonUTF8Data: reply.jsonUTF8Data()), reply)
    }

    func testSuccessfulEmptyIndexIsNotAnError() throws {
        XCTAssertEqual(try checkIndex(.success(.with { $0.logFilesResult.result = .success })), [])
    }

    func testUnavailableAndFutureResultsStayTyped() throws {
        let codes: [(Mavsdk_Rpc_LogFiles_LogFilesResult.Result, LogFiles.LogFilesResult.Result)] = [
            (.noLogfiles, .noLogfiles), (.timeout, .timeout), (.UNRECOGNIZED(176), .UNRECOGNIZED(176)),
        ]
        for (wire, expected) in codes {
            let reply = Reply.with {
                $0.logFilesResult = .with { $0.result = wire; $0.resultStr = "fixture index unavailable" }
            }
            XCTAssertThrowsError(try checkIndex(.success(reply))) {
                let error = $0 as? LogFiles.LogFilesError
                XCTAssertEqual(error?.code, expected)
                XCTAssertEqual(error?.description, "fixture index unavailable")
            }
        }
    }

    func testTransportStatusStaysDistinctFromResult() throws {
        XCTAssertThrowsError(try checkIndex(.failure(.init(code: .unavailable)))) {
            XCTAssertEqual(($0 as? GRPCStatus)?.code, .unavailable)
        }
    }
    private let fixtureEntry = LogFiles.Entry(id: 7, date: "", sizeBytes: 10)

    private func event(_ result: Mavsdk_Rpc_LogFiles_LogFilesResult.Result, progress: Float? = nil) -> ProgressReply {
        .with {
            $0.logFilesResult.result = result
            if let progress { $0.progress.progress = progress }
        }
    }

    private func readStream(_ events: [ProgressReply], status: GRPCStatus = .ok) throws -> [Float] {
        try withPlugin(LogIndexProvider(.success(.init()), events: events, status: status)) { plugin in
            let stream: Observable<LogFiles.ProgressData> = plugin.downloadLogFile(entry: fixtureEntry, path: "fixture.log")
            return try stream.toBlocking(timeout: 3).toArray().map(\.progress)
        }
    }

    func testV4DownloadStreamPreservesProgressOrderingAndZero() throws {
        XCTAssertEqual(try readStream([event(.next, progress: 0), event(.next, progress: 0.75), event(.success)]), [0, 0.75])
    }

    func testV4CancellationUsesNewRouteAndTypedResult() throws {
        try withPlugin(LogIndexProvider(.success(.init()))) { plugin in
            _ = try plugin.cancelDownloadLogFile().asObservable().toBlocking(timeout: 3).toArray()
        }
        // Independently encoded v4 enum tag/value in nested result message.
        let cancelled = try ProgressReply(serializedData: Data([0x0a, 2, 8, 8]))
        XCTAssertThrowsError(try readStream([cancelled])) {
            XCTAssertEqual(($0 as? LogFiles.LogFilesError)?.code, .cancelled)
        }
    }

    func testV4DownloadRejectsMissingProgressOrMissingTerminalResult() throws {
        for events in [[event(.next)], [event(.next, progress: 0.25)], [.init()]] {
            XCTAssertThrowsError(try readStream(events)) { XCTAssertTrue($0 is LogFiles.RuntimeLogFilesError) }
        }
    }

    func testV4DownloadReportsTransportFailure() throws {
        for events in [[], [event(.success)]] {
            XCTAssertThrowsError(try readStream(events, status: .init(code: .unavailable))) {
                XCTAssertEqual(($0 as? GRPCStatus)?.code, .unavailable)
            }
        }
    }

    func testLegacySingleUsesV4StreamWithoutCallingRemovedRPC() throws {
        try withPlugin(LogIndexProvider(.success(.init()), events: [event(.next, progress: 0.5), event(.success)])) { plugin in
            let call: Single<LogFiles.ProgressData> = plugin.downloadLogFile(entry: fixtureEntry, path: "fixture.log")
            XCTAssertEqual(try call.toBlocking(timeout: 3).single().progress, 1)
        }
    }

    func testIndexMissingResultDoesNotLookLikeAnExplicitServerError() throws {
        XCTAssertThrowsError(try checkIndex(.success(.init()))) { XCTAssertTrue($0 is LogFiles.RuntimeLogFilesError) }
    }

}
