import GRPC
import NIO
import RxBlocking
import RxSwift
import XCTest
@testable import Mavsdk

private final class DirectoryInventoryFixture: Mavsdk_Rpc_Ftp_FtpServiceProvider {
    typealias Reply = Mavsdk_Rpc_Ftp_ListDirectoryResponse
    let interceptors: Mavsdk_Rpc_Ftp_FtpServiceServerInterceptorFactoryProtocol? = nil
    let reply: Reply
    init(_ reply: Reply) { self.reply = reply }

    func reset(request: Mavsdk_Rpc_Ftp_ResetRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_Ftp_ResetResponse> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }

    func subscribeDownload(request: Mavsdk_Rpc_Ftp_SubscribeDownloadRequest, context: StreamingResponseCallContext<Mavsdk_Rpc_Ftp_DownloadResponse>) -> EventLoopFuture<GRPCStatus> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }

    func subscribeUpload(request: Mavsdk_Rpc_Ftp_SubscribeUploadRequest, context: StreamingResponseCallContext<Mavsdk_Rpc_Ftp_UploadResponse>) -> EventLoopFuture<GRPCStatus> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }

    func listDirectory(request: Mavsdk_Rpc_Ftp_ListDirectoryRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_Ftp_ListDirectoryResponse> {
        guard request.remoteDir == "/fixture" else {
            return context.eventLoop.makeFailedFuture(GRPCStatus(code: .invalidArgument, message: "Only synthetic inventory is available"))
        }
        return context.eventLoop.makeSucceededFuture(reply)
    }

    func createDirectory(request: Mavsdk_Rpc_Ftp_CreateDirectoryRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_Ftp_CreateDirectoryResponse> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }

    func removeDirectory(request: Mavsdk_Rpc_Ftp_RemoveDirectoryRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_Ftp_RemoveDirectoryResponse> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }

    func removeFile(request: Mavsdk_Rpc_Ftp_RemoveFileRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_Ftp_RemoveFileResponse> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }

    func rename(request: Mavsdk_Rpc_Ftp_RenameRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_Ftp_RenameResponse> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }

    func areFilesIdentical(request: Mavsdk_Rpc_Ftp_AreFilesIdenticalRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_Ftp_AreFilesIdenticalResponse> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }

    func setRootDirectory(request: Mavsdk_Rpc_Ftp_SetRootDirectoryRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_Ftp_SetRootDirectoryResponse> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }

    func setTargetCompid(request: Mavsdk_Rpc_Ftp_SetTargetCompidRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_Ftp_SetTargetCompidResponse> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }

    func getOurCompid(request: Mavsdk_Rpc_Ftp_GetOurCompidRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_Ftp_GetOurCompidResponse> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
}

final class FtpDirectoryInventoryTests: XCTestCase {
    private func withInventory(_ reply: DirectoryInventoryFixture.Reply, _ run: (Ftp) throws -> Void) throws {
        let group = MultiThreadedEventLoopGroup(numberOfThreads: 1)
        defer { try? group.syncShutdownGracefully() }
        let fixture = DirectoryInventoryFixture(reply)
        let server = try Server.insecure(group: group).withServiceProviders([fixture]).bind(host: "127.0.0.1", port: 0).wait()
        defer { _ = try? server.initiateGracefulShutdown().wait() }
        let port = try XCTUnwrap(server.channel.localAddress?.port)
        let channel = ClientConnection.insecure(group: group).connect(host: "127.0.0.1", port: port)
        defer { _ = try? channel.close().wait() }
        try run(Ftp(service: .init(channel: channel), scheduler: SerialDispatchQueueScheduler(qos: .default), eventLoopGroup: group))
    }

    func testDirectoryEntriesRetainMetadataOrderingAndNames() throws {
        let reply = DirectoryInventoryFixture.Reply.with {
            $0.ftpResult.result = .success
            $0.data.entries = [
                .with { $0.name = "Café"; $0.entryType = .directory },
                .with { $0.name = "example.txt"; $0.entryType = .file; $0.sizeBytes = .max; $0.modificationTimeS = 1000 },
                .with { $0.name = "other"; $0.entryType = .UNRECOGNIZED(99) },
                .with { $0.name = "bare" }
            ]
        }
        try withInventory(reply) { ftp in
            let entries = try ftp.directoryEntries(remoteDir: "/fixture").toBlocking(timeout: 3).single()
            XCTAssertEqual(entries.map(\.name), ["Café", "example.txt", "other", "bare"])
            XCTAssertEqual(entries.map(\.kind), [.directory, .file, .unrecognized(99), .unknown])
            XCTAssertEqual(entries.map(\.sizeBytes), [0, .max, 0, 0])
            XCTAssertEqual(entries.map(\.modificationTimeSeconds), [nil, 1000, nil, nil])
            XCTAssertEqual(try ftp.listDirectory(remoteDir: "/fixture").toBlocking(timeout: 3).single(), entries.map(\.name))
        }
    }

    func testEmptyListingAndMissingDataAreDifferent() throws {
        try withInventory(.with { $0.ftpResult.result = .success; $0.data = .init() }) {
            XCTAssertEqual(try $0.directoryEntries(remoteDir: "/fixture").toBlocking(timeout: 3).single(), [])
        }
        try withInventory(.with { $0.ftpResult.result = .success }) {
            XCTAssertThrowsError(try $0.directoryEntries(remoteDir: "/fixture").toBlocking(timeout: 3).single()) {
                XCTAssertEqual(($0 as? Ftp.RuntimeFtpError)?.description, "Missing directory listing")
            }
        }
        try withInventory(.init()) {
            XCTAssertThrowsError(try $0.directoryEntries(remoteDir: "/fixture").toBlocking(timeout: 3).single()) {
                XCTAssertEqual(($0 as? Ftp.RuntimeFtpError)?.description, "Missing directory result")
            }
        }
    }

    func testDirectoryKeepsRemoteAndTransportFailuresSeparate() throws {
        try withInventory(.with { $0.ftpResult = .with { $0.result = .timeout; $0.resultStr = "fixture timeout" } }) { ftp in
            XCTAssertThrowsError(try ftp.directoryEntries(remoteDir: "/fixture").toBlocking(timeout: 3).single()) {
                XCTAssertEqual(($0 as? Ftp.FtpError)?.code, .timeout)
                XCTAssertEqual(($0 as? Ftp.FtpError)?.description, "fixture timeout")
            }
            XCTAssertThrowsError(try ftp.directoryEntries(remoteDir: "/not-a-fixture").toBlocking(timeout: 3).single()) {
                XCTAssertEqual(($0 as? GRPCStatus)?.code, .invalidArgument)
            }
        }
    }
}
