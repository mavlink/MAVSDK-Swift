import GRPC
import NIO
import XCTest
@testable import Mavsdk

/// Exercises the exact generated async client on synthetic in-process services.
final class AsyncReadOnlyTransportTests: XCTestCase {
    private func withTransport<T>(
        _ providers: [CallHandlerProvider], _ run: (ClientConnection) async throws -> T
    ) async throws -> T {
        let group = MultiThreadedEventLoopGroup(numberOfThreads: 1)
        defer { group.shutdownGracefully { _ in } }
        let server = try await Server.insecure(group: group).withServiceProviders(providers)
            .bind(host: "127.0.0.1", port: 0).get()
        do {
            let port = try XCTUnwrap(server.channel.localAddress?.port)
            let channel = ClientConnection.insecure(group: group).connect(host: "127.0.0.1", port: port)
            do {
                let answer = try await run(channel)
                try await channel.close().get()
                try await server.initiateGracefulShutdown().get()
                return answer
            } catch {
                _ = try? await channel.close().get()
                throw error
            }
        } catch {
            _ = try? await server.initiateGracefulShutdown().get()
            throw error
        }
    }

    private let bounded = CallOptions(timeLimit: .timeout(.seconds(3)))

    func testAsyncInfoUnaryCallsPreserveIndependentReplyFields() async throws {
        let work = InfoFixtureProvider(versionResult: .success, supportsMetadata: true, replyShape: .complete)
        try await withTransport([work]) { channel in
            let c = Mavsdk_Rpc_Info_InfoServiceAsyncClient(channel: channel, defaultCallOptions: bounded)
            let id = try await c.getIdentification(.init())
            XCTAssertEqual(id.identification.legacyUid, .max - 3)
            XCTAssertEqual(id.identification.hardwareUid, "synthetic-hardware")
            let product = try await c.getProduct(.init())
            XCTAssertEqual(product.product.productID, 42)
            let version = try await c.makeGetVersionCall(.init()).response
            XCTAssertEqual(version.version.flightSwMajor, 4)
            let speed = try await c.getSpeedFactor(.init())
            XCTAssertEqual(speed.speedFactor, 0.5)
        }
    }

    func testAsyncInfoStreamReportsBothRepliesAndStatus() async throws {
        let work = InfoFixtureProvider(versionResult: .success, supportsMetadata: false, replyShape: .complete)
        try await withTransport([work]) { channel in
            let c = Mavsdk_Rpc_Info_InfoServiceAsyncClient(channel: channel)
            let call = c.makeSubscribeFlightInformationCall(.init(), callOptions: bounded)
            var timestamps: [UInt32] = []
            for try await reply in call.responseStream {
                timestamps.append(reply.flightInfo.timeBootMs)
            }
            let status = await call.status
            XCTAssertEqual(status, .ok)
            XCTAssertEqual(timestamps, [120, 200])
            var values: [UInt32] = []
            for try await reply in c.subscribeFlightInformation(.init(), callOptions: bounded) {
                values.append(reply.flightInfo.timeBootMs)
            }
            XCTAssertEqual(values, timestamps)
        }
    }

    func testAsyncMetadataRequestAndStreamUseTheirOwnResponseTypes() async throws {
        let reply = MetadataReply.with { $0.componentMetadataResult = .init(); $0.response.jsonMetadata = "{}" }
        let events: [MetadataEvent] = [19, 7].map { id in .with { $0.data.compid = id } }
        try await withTransport([MetadataFixture(reply: reply, events: events, status: .ok)]) { channel in
            let c = Mavsdk_Rpc_ComponentMetadata_ComponentMetadataServiceAsyncClient(channel: channel)
            let request = Mavsdk_Rpc_ComponentMetadata_GetMetadataRequest.with {
                $0.compid = .max; $0.metadataType = .init(rawValue: 1)!
            }
            let response = try await c.makeGetMetadataCall(request, callOptions: bounded).response
            XCTAssertEqual(response, reply)
            let ordinary = try await c.getMetadata(request, callOptions: bounded)
            XCTAssertEqual(ordinary, reply)
            var captured: [UInt32] = []
            for try await value in c.subscribeMetadataAvailable(.init(), callOptions: bounded) {
                captured.append(value.data.compid)
            }
            XCTAssertEqual(captured, [19, 7])
            let call = c.makeSubscribeMetadataAvailableCall(.init(), callOptions: bounded)
            var replies: [MetadataEvent] = []
            for try await value in call.responseStream { replies.append(value) }
            let status = await call.status
            XCTAssertEqual(status, .ok)
            XCTAssertEqual(replies, events)
        }
    }

    func testAsyncCoreStreamDeliversTerminalFailureAndOrderedStates() async throws {
        try await withTransport([ConnectionFixture(.ordered)]) { channel in
            let c = Mavsdk_Rpc_Core_CoreServiceAsyncClient(channel: channel, defaultCallOptions: bounded)
            var captured: [Bool] = []
            let call = c.makeSubscribeConnectionStateCall(.init())
            for try await reply in call.responseStream { captured.append(reply.connectionState.isConnected) }
            XCTAssertEqual(captured, [true, false, true])
        }
        try await withTransport([ConnectionFixture(.disconnect)]) { channel in
            let c = Mavsdk_Rpc_Core_CoreServiceAsyncClient(channel: channel)
            do {
                for try await _ in c.subscribeConnectionState(.init(), callOptions: bounded) {
                    XCTFail("Unexpected connection payload")
                }
                XCTFail("A non-OK status must not complete successfully")
            } catch {
                XCTAssertEqual((error as? GRPCStatus)?.code, .unavailable)
            }
        }
    }

    func testAsyncParameterReadRequestsKeepTheirTypes() async throws {
        try await withTransport([ReadParameterFixture(result: .success, params: .init())]) { channel in
            let c = Mavsdk_Rpc_Param_ParamServiceAsyncClient(channel: channel, defaultCallOptions: bounded)
            let integer = try await c.getParamInt(.with { $0.name = "TEST_INTEGER" })
            let float = try await c.getParamFloat(.with { $0.name = "TEST_FLOAT" })
            let text = try await c.makeGetParamCustomCall(.with { $0.name = "TEST_TEXT" }).response
            let all = try await c.getAllParams(.init())
            XCTAssertEqual(integer.value, .min)
            XCTAssertEqual(float.value, -0.625)
            XCTAssertEqual(text.value, "fixture café")
            XCTAssertTrue(all.hasParams)
            XCTAssertTrue(all.params.customParams.isEmpty)
        }
    }

    func testAsyncLogIndexUsesManifestWithoutReadingFiles() async throws {
        let result = Mavsdk_Rpc_LogFiles_GetEntriesResponse.with {
            $0.logFilesResult.result = .success
            $0.entries = [.with { $0.id = 17; $0.sizeBytes = .max }]
        }
        try await withTransport([LogIndexProvider(.success(result))]) { channel in
            let c = Mavsdk_Rpc_LogFiles_LogFilesServiceAsyncClient(channel: channel, defaultCallOptions: bounded)
            let first = try await c.getEntries(.init())
            let second = try await c.makeGetEntriesCall(.init(), callOptions: bounded).response
            XCTAssertEqual(first, result)
            XCTAssertEqual(second, result)
        }
    }
    func testAsyncProvidersDispatchReadOnlyMetadataAndInventory() async throws {
        try await withTransport([AsyncInfoFixture(), AsyncComponentMetadataFixture(), AsyncParamFixture(),
                                 AsyncCoreFixture(), AsyncLogFilesFixture()]) { channel in
            let info = Mavsdk_Rpc_Info_InfoServiceAsyncClient(channel: channel, defaultCallOptions: bounded)
            let id = try await info.getIdentification(.init())
            let product = try await info.getProduct(.init())
            let version = try await info.getVersion(.init())
            let speed = try await info.getSpeedFactor(.init())
            XCTAssertEqual(id.identification.legacyUid, 114)
            XCTAssertEqual(product.product.productName, "loopback product")
            XCTAssertEqual(version.version.osSwMajor, 42)
            XCTAssertEqual(speed.speedFactor, 0.125)
            var ticks: [UInt32] = []
            for try await event in info.subscribeFlightInformation(.init()) { ticks.append(event.flightInfo.timeBootMs) }
            XCTAssertEqual(ticks, [11, 12])

            let metadata = Mavsdk_Rpc_ComponentMetadata_ComponentMetadataServiceAsyncClient(channel: channel, defaultCallOptions: bounded)
            let response = try await metadata.getMetadata(.with { $0.compid = 29 })
            XCTAssertEqual(response.response.jsonMetadata, #"{"schema":2}"#)
            var ids: [UInt32] = []
            for try await notice in metadata.subscribeMetadataAvailable(.init()) { ids.append(notice.data.compid) }
            XCTAssertEqual(ids, [29])
            do {
                _ = try await metadata.getMetadata(.init())
                XCTFail("Missing metadata should return transport not-found")
            } catch {
                XCTAssertEqual((error as? GRPCStatus)?.code, .notFound)
            }

            let core = Mavsdk_Rpc_Core_CoreServiceAsyncClient(channel: channel, defaultCallOptions: bounded)
            var statuses: [Bool] = []
            for try await state in core.subscribeConnectionState(.init()) { statuses.append(state.connectionState.isConnected) }
            XCTAssertEqual(statuses, [true, false])

            let param = Mavsdk_Rpc_Param_ParamServiceAsyncClient(channel: channel, defaultCallOptions: bounded)
            let integer = try await param.getParamInt(.init())
            let float = try await param.getParamFloat(.init())
            let custom = try await param.getParamCustom(.init())
            let multiple = try await param.getAllParams(.init())
            XCTAssertEqual(integer.value, -12)
            XCTAssertEqual(float.value, 1.75)
            XCTAssertEqual(custom.value, "fixture 雪")
            XCTAssertTrue(multiple.hasParams)

            let logs = Mavsdk_Rpc_LogFiles_LogFilesServiceAsyncClient(channel: channel, defaultCallOptions: bounded)
            let entries = try await logs.getEntries(.init())
            XCTAssertEqual(entries.entries.map(\.id), [17])
        }
    }

}
