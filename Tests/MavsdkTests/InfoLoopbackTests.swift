import GRPC
import NIO
import RxBlocking
import RxSwift
import XCTest
@testable import Mavsdk

enum ReplyShape {
    case complete, noResult, noPayload, explicitDefaults
}

final class InfoFixtureProvider: Mavsdk_Rpc_Info_InfoServiceProvider {
    let versionResult: Mavsdk_Rpc_Info_InfoResult.Result
    let supportsMetadata: Bool
    let replyShape: ReplyShape
    init(versionResult: Mavsdk_Rpc_Info_InfoResult.Result, supportsMetadata: Bool, replyShape: ReplyShape) {
        self.replyShape = replyShape
        self.versionResult = versionResult
        self.supportsMetadata = supportsMetadata
    }
    private var metadataResult: Mavsdk_Rpc_Info_InfoResult {
        .with {
            $0.result = versionResult
            $0.resultStr = "metadata fixture"
        }
    }
    let interceptors: Mavsdk_Rpc_Info_InfoServiceServerInterceptorFactoryProtocol? = nil

    private func unsupported<T>(_ context: StatusOnlyCallContext) -> EventLoopFuture<T> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented, message: "fixture route not enabled"))
    }
    func subscribeFlightInformation(request: Mavsdk_Rpc_Info_SubscribeFlightInformationRequest, context: StreamingResponseCallContext<Mavsdk_Rpc_Info_FlightInformationResponse>) -> EventLoopFuture<GRPCStatus> {
        if versionResult == .unknown {
            return context.eventLoop.makeSucceededFuture(.init(code: .unavailable, message: "fixture unavailable"))
        }
        if versionResult == .informationNotReceivedYet {
            return context.sendResponse(.init()).map { .ok }
        }
        var first = Mavsdk_Rpc_Info_FlightInformationResponse()
        first.flightInfo.timeBootMs = 120
        first.flightInfo.durationSinceArmingMs = 50
        var second = first
        second.flightInfo.timeBootMs = 200
        second.flightInfo.durationSinceArmingMs = 130
        return context.sendResponse(first).flatMap {
            context.sendResponse(second)
        }.map { .ok }
    }
    func getIdentification(request: Mavsdk_Rpc_Info_GetIdentificationRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_Info_GetIdentificationResponse> {
        guard supportsMetadata else { return unsupported(context) }
        return context.eventLoop.makeSucceededFuture(.with {
            if replyShape != .noResult { $0.infoResult = metadataResult }
            if replyShape == .explicitDefaults {
                $0.identification = .init()
            } else if replyShape != .noPayload {
                $0.identification.hardwareUid = "synthetic-hardware"
                $0.identification.legacyUid = UInt64.max - 3
            }
        })
    }
    func getProduct(request: Mavsdk_Rpc_Info_GetProductRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_Info_GetProductResponse> {
        guard supportsMetadata else { return unsupported(context) }
        return context.eventLoop.makeSucceededFuture(.with {
            if replyShape != .noResult { $0.infoResult = metadataResult }
            if replyShape == .explicitDefaults {
                $0.product = .init()
            } else if replyShape != .noPayload {
                $0.product.vendorID = 10
                $0.product.vendorName = "Fixture vendor"
                $0.product.productID = 42
                $0.product.productName = "Fixture board"
            }
        })
    }
    func getSpeedFactor(request: Mavsdk_Rpc_Info_GetSpeedFactorRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_Info_GetSpeedFactorResponse> {
        guard supportsMetadata else { return unsupported(context) }
        return context.eventLoop.makeSucceededFuture(.with {
            if replyShape != .noResult { $0.infoResult = metadataResult }
            $0.speedFactor = replyShape == .explicitDefaults ? 0 : 0.5
        })
    }
    func getVersion(request: Mavsdk_Rpc_Info_GetVersionRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_Info_GetVersionResponse> {
        var response = Mavsdk_Rpc_Info_GetVersionResponse()
        if replyShape != .noResult {
            response.infoResult.result = versionResult
            response.infoResult.resultStr = "fixture result"
        }
        if replyShape == .explicitDefaults {
            response.version = .init()
        } else if replyShape != .noPayload {
            response.version.flightSwMajor = 4
            response.version.flightSwMinor = 3
            response.version.flightSwGitHash = "fixture"
        }
        return context.eventLoop.makeSucceededFuture(response)
    }
}

final class InfoLoopbackTests: XCTestCase {
    private func withInfo(result: Mavsdk_Rpc_Info_InfoResult.Result, supportsMetadata: Bool = false, replyShape: ReplyShape = .complete, _ test: (Info) throws -> Void) throws {
        let group = MultiThreadedEventLoopGroup(numberOfThreads: 2)
        defer { try? group.syncShutdownGracefully() }
        let server = try Server.insecure(group: group)
            .withServiceProviders([InfoFixtureProvider(versionResult: result, supportsMetadata: supportsMetadata, replyShape: replyShape)])
            .bind(host: "127.0.0.1", port: 0).wait()
        defer { _ = try? server.close().wait() }
        let port = try XCTUnwrap(server.channel.localAddress?.port)
        let channel = ClientConnection.insecure(group: group).connect(host: "127.0.0.1", port: port)
        defer { _ = try? channel.close().wait() }
        let service = Mavsdk_Rpc_Info_InfoServiceClient(channel: channel)
        let plugin = Info(service: service, scheduler: ConcurrentDispatchQueueScheduler(qos: .default), eventLoopGroup: group)
        try test(plugin)
    }

    func testReadOnlyFlightInformationStreamsInOrder() throws {
        try withInfo(result: .success) { info in
            let values = try info.flightInformation().toBlocking(timeout: 3).toArray()
            XCTAssertEqual(values.map(\.timeBootMs), [120, 200])
            XCTAssertEqual(values.map(\.durationSinceArmingMs), [50, 130])
        }
    }

    func testLegacyFlightInformationGetterReturnsFirstV4Report() throws {
        try withInfo(result: .success) { info in
            let result = try info.getFlightInformation().toBlocking(timeout: 3).single()
            XCTAssertEqual(result.timeBootMs, 120)
            XCTAssertEqual(result.durationSinceArmingMs, 50)
        }
    }

    func testReadOnlyStreamReportsTransportStatus() throws {
        try withInfo(result: .unknown) { info in
            XCTAssertThrowsError(try info.flightInformation().toBlocking(timeout: 3).toArray()) { error in
                XCTAssertEqual((error as? GRPCStatus)?.code, .unavailable)
            }
        }
    }

    func testReadOnlyStreamRejectsMissingPayload() throws {
        try withInfo(result: .informationNotReceivedYet) { info in
            XCTAssertThrowsError(try info.flightInformation().toBlocking(timeout: 3).toArray()) { error in
                XCTAssertTrue(error is Info.RuntimeInfoError, "\(error)")
            }
        }
    }

    func testReadOnlyVersionReturnsDecodedFields() throws {
        try withInfo(result: .success) { info in
            let value = try info.getVersion().toBlocking(timeout: 3).single()
            XCTAssertEqual(value.flightSwMajor, 4)
            XCTAssertEqual(value.flightSwMinor, 3)
            XCTAssertEqual(value.flightSwGitHash, "fixture")
        }
    }
    func testReadOnlyVersionReportsProtocolError() throws {
        try withInfo(result: .unknown) { info in
            XCTAssertThrowsError(try info.getVersion().toBlocking(timeout: 3).single()) { error in
                XCTAssertTrue(error is Info.InfoError, "\(error)")
            }
        }
    }
    func testReadOnlyProductPropagatesTransportStatus() throws {
        try withInfo(result: .success) { info in
            XCTAssertThrowsError(try info.getProduct().toBlocking(timeout: 3).single()) { error in
                XCTAssertEqual((error as? GRPCStatus)?.code, .unimplemented)
            }
        }
    }

    func testReadOnlyIdentificationPreservesFullWidthIdentifier() throws {
        try withInfo(result: .success, supportsMetadata: true) { info in
            let value = try info.getIdentification().toBlocking(timeout: 3).single()
            XCTAssertEqual(value.hardwareUid, "synthetic-hardware")
            XCTAssertEqual(value.legacyUid, UInt64.max - 3)
        }
    }

    func testReadOnlyProductPreservesIdentifiersAndNames() throws {
        try withInfo(result: .success, supportsMetadata: true) { info in
            let value = try info.getProduct().toBlocking(timeout: 3).single()
            XCTAssertEqual(value.vendorID, 10)
            XCTAssertEqual(value.vendorName, "Fixture vendor")
            XCTAssertEqual(value.productID, 42)
            XCTAssertEqual(value.productName, "Fixture board")
        }
    }

    func testReadOnlySpeedFactorPreservesFraction() throws {
        try withInfo(result: .success, supportsMetadata: true) { info in
            XCTAssertEqual(try info.getSpeedFactor().toBlocking(timeout: 3).single(), 0.5)
        }
    }

    func testMetadataErrorsDoNotLeakFixturePayload() throws {
        try withInfo(result: .informationNotReceivedYet, supportsMetadata: true) { info in
            let checks: [() throws -> Void] = [
                { _ = try info.getIdentification().toBlocking(timeout: 3).single() },
                { _ = try info.getProduct().toBlocking(timeout: 3).single() },
                { _ = try info.getSpeedFactor().toBlocking(timeout: 3).single() },
            ]
            for check in checks {
                XCTAssertThrowsError(try check()) {
                    XCTAssertEqual(($0 as? Info.InfoError)?.code, .informationNotReceivedYet)
                    XCTAssertEqual(($0 as? Info.InfoError)?.description, "metadata fixture")
                }
            }
        }
    }
    func testSuccessfulResultWithoutMetadataIsNotInvented() throws {
        try withInfo(result: .success, supportsMetadata: true, replyShape: .noPayload) { info in
            let checks: [(String, () throws -> Void)] = [
                ("identification", { _ = try info.getIdentification().toBlocking(timeout: 3).single() }),
                ("product", { _ = try info.getProduct().toBlocking(timeout: 3).single() }),
                ("version", { _ = try info.getVersion().toBlocking(timeout: 3).single() }),
            ]
            for (name, check) in checks {
                XCTAssertThrowsError(try check()) {
                    XCTAssertEqual(($0 as? Info.RuntimeInfoError)?.description, "Missing \(name) payload")
                }
            }
        }
    }

    func testMissingResultIsNotReportedAsServerUnknown() throws {
        try withInfo(result: .success, supportsMetadata: true, replyShape: .noResult) { info in
            let checks: [(String, () throws -> Void)] = [
                ("GetIdentification", { _ = try info.getIdentification().toBlocking(timeout: 3).single() }),
                ("GetProduct", { _ = try info.getProduct().toBlocking(timeout: 3).single() }),
                ("GetVersion", { _ = try info.getVersion().toBlocking(timeout: 3).single() }),
                ("GetSpeedFactor", { _ = try info.getSpeedFactor().toBlocking(timeout: 3).single() }),
            ]
            for (name, check) in checks {
                XCTAssertThrowsError(try check()) {
                    XCTAssertEqual(($0 as? Info.RuntimeInfoError)?.description, "Missing result from \(name)")
                }
            }
        }
    }

    func testExplicitDefaultsAreValidAndDistinctFromMissingMessages() throws {
        try withInfo(result: .success, supportsMetadata: true, replyShape: .explicitDefaults) { info in
            XCTAssertEqual(try info.getIdentification().toBlocking(timeout: 3).single().legacyUid, 0)
            XCTAssertEqual(try info.getProduct().toBlocking(timeout: 3).single().vendorName, "")
            XCTAssertEqual(try info.getVersion().toBlocking(timeout: 3).single().flightSwMajor, 0)
            XCTAssertEqual(try info.getSpeedFactor().toBlocking(timeout: 3).single(), 0)
        }
    }

    func testUnknownFutureResultIsPreservedAsTypedError() throws {
        try withInfo(result: .UNRECOGNIZED(173), supportsMetadata: true) { info in
            XCTAssertThrowsError(try info.getVersion().toBlocking(timeout: 3).single()) {
                XCTAssertEqual(($0 as? Info.InfoError)?.code, .UNRECOGNIZED(173))
            }
        }
    }

}
