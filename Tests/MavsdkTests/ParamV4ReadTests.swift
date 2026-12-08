import Foundation
import GRPC
import NIO
import RxBlocking
import RxSwift
import XCTest
@testable import Mavsdk

final class ReadParameterFixture: Mavsdk_Rpc_Param_ParamServiceProvider {
    typealias WireResult = Mavsdk_Rpc_Param_ParamResult.Result
    let interceptors: Mavsdk_Rpc_Param_ParamServiceServerInterceptorFactoryProtocol? = nil
    let result: WireResult?
    let params: Mavsdk_Rpc_Param_AllParams?

    init(result: WireResult?, params: Mavsdk_Rpc_Param_AllParams?) {
        self.result = result
        self.params = params
    }

    private var resultMessage: Mavsdk_Rpc_Param_ParamResult? {
        result.map { code in .with { $0.result = code; $0.resultStr = "fixture" } }
    }

    private func invalidName<Value>(_ context: StatusOnlyCallContext) -> EventLoopFuture<Value> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .invalidArgument))
    }

    func getParamInt(request: Mavsdk_Rpc_Param_GetParamIntRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_Param_GetParamIntResponse> {
        guard request.name == "TEST_INTEGER" else { return invalidName(context) }
        return context.eventLoop.makeSucceededFuture(.with {
            if let resultMessage { $0.paramResult = resultMessage }
            $0.value = .min
        })
    }

    func getParamFloat(request: Mavsdk_Rpc_Param_GetParamFloatRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_Param_GetParamFloatResponse> {
        guard request.name == "TEST_FLOAT" else { return invalidName(context) }
        return context.eventLoop.makeSucceededFuture(.with {
            if let resultMessage { $0.paramResult = resultMessage }
            $0.value = -0.625
        })
    }

    func getParamCustom(request: Mavsdk_Rpc_Param_GetParamCustomRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_Param_GetParamCustomResponse> {
        guard request.name == "TEST_TEXT" else { return invalidName(context) }
        return context.eventLoop.makeSucceededFuture(.with {
            if let resultMessage { $0.paramResult = resultMessage }
            $0.value = "fixture café"
        })
    }

    func getAllParams(request: Mavsdk_Rpc_Param_GetAllParamsRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_Param_GetAllParamsResponse> {
        context.eventLoop.makeSucceededFuture(.with { if let params { $0.params = params } })
    }

    // These fixture routes never write anything or connect to a vehicle.
    func setParamInt(request: Mavsdk_Rpc_Param_SetParamIntRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_Param_SetParamIntResponse> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
    func setParamFloat(request: Mavsdk_Rpc_Param_SetParamFloatRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_Param_SetParamFloatResponse> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
    func setParamCustom(request: Mavsdk_Rpc_Param_SetParamCustomRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_Param_SetParamCustomResponse> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
    func selectComponent(request: Mavsdk_Rpc_Param_SelectComponentRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_Param_SelectComponentResponse> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
}

final class ParamV4ReadTests: XCTestCase {
    private func withParam<T>(result: ReadParameterFixture.WireResult? = .success,
                              params: Mavsdk_Rpc_Param_AllParams? = .init(),
                              _ run: (Param) throws -> T) throws -> T {
        let fixture = ReadParameterFixture(result: result, params: params)
        let group = MultiThreadedEventLoopGroup(numberOfThreads: 2)
        defer { try? group.syncShutdownGracefully() }
        let server = try Server.insecure(group: group).withServiceProviders([fixture])
            .bind(host: "127.0.0.1", port: 0).wait()
        defer { _ = try? server.close().wait() }
        let channel = ClientConnection.insecure(group: group)
            .connect(host: "127.0.0.1", port: try XCTUnwrap(server.channel.localAddress?.port))
        defer { _ = try? channel.close().wait() }
        let service = Mavsdk_Rpc_Param_ParamServiceClient(channel: channel)
        return try run(Param(service: service, scheduler: ConcurrentDispatchQueueScheduler(qos: .default), eventLoopGroup: group))
    }

    func testIntReadPreservesSignedRange() throws {
        try withParam { XCTAssertEqual(try $0.getParamInt(name: "TEST_INTEGER").toBlocking(timeout: 3).single(), .min) }
    }

    func testFloatReadPreservesExactFraction() throws {
        try withParam { XCTAssertEqual(try $0.getParamFloat(name: "TEST_FLOAT").toBlocking(timeout: 3).single(), -0.625) }
    }

    func testCustomReadPreservesUTF8() throws {
        try withParam { XCTAssertEqual(try $0.getParamCustom(name: "TEST_TEXT").toBlocking(timeout: 3).single(), "fixture café") }
    }

    func testMissingResultIsDistinctFromExplicitUnknown() throws {
        try withParam(result: nil) {
            XCTAssertThrowsError(try $0.getParamInt(name: "TEST_INTEGER").toBlocking(timeout: 3).single()) {
                XCTAssertEqual(($0 as? Param.RuntimeParamError)?.description, "Missing parameter result")
            }
        }
        try withParam(result: .unknown) {
            XCTAssertThrowsError(try $0.getParamFloat(name: "TEST_FLOAT").toBlocking(timeout: 3).single()) {
                XCTAssertEqual(($0 as? Param.ParamError)?.code, .unknown)
            }
        }
    }

    func testNewV4ResultValuesAndFutureErrorsStayTyped() throws {
        let expected: [Param.ParamResult.Result] = [.failed, .doesNotExist, .valueOutOfRange, .permissionDenied,
                                                     .componentNotFound, .readOnly, .typeUnsupported, .typeMismatch, .readFail]
        for (offset, code) in expected.enumerated() {
            // Independent protobuf result field and numeric v4 tag.
            let raw = 8 + offset
            let wire = try Mavsdk_Rpc_Param_ParamResult(serializedData: Data([8, UInt8(raw)]))
            XCTAssertEqual(wire.result.rawValue, raw)
            XCTAssertEqual(code.rpcResult, wire.result)
            XCTAssertEqual(Param.ParamResult.Result.translateFromRpc(wire.result), code)
        }
        for (wire, code) in [(ReadParameterFixture.WireResult.readFail, Param.ParamResult.Result.readFail),
                             (.UNRECOGNIZED(96), .UNRECOGNIZED(96))] {
            try withParam(result: wire) {
                XCTAssertThrowsError(try $0.getParamCustom(name: "TEST_TEXT").toBlocking(timeout: 3).single()) {
                    XCTAssertEqual(($0 as? Param.ParamError)?.code, code)
                    XCTAssertEqual(($0 as? Param.ParamError)?.description, "fixture")
                }
            }
        }
    }

    func testTransportFailureDoesNotBecomeProtocolError() throws {
        try withParam {
            XCTAssertThrowsError(try $0.getParamInt(name: "invalid").toBlocking(timeout: 3).single()) {
                XCTAssertEqual(($0 as? GRPCStatus)?.code, .invalidArgument)
            }
        }
    }

    func testReadAllPreservesGroupingAndOrder() throws {
        let wire = Mavsdk_Rpc_Param_AllParams.with {
            $0.intParams = [.with { $0.name = "B"; $0.value = -2 }, .with { $0.name = "A" }]
            $0.floatParams = [.with { $0.name = "F"; $0.value = 1.25 }]
            $0.customParams = [.with { $0.name = "S"; $0.value = "✓" }]
        }
        let values = try withParam(params: wire) { try $0.getAllParams().toBlocking(timeout: 3).single() }
        XCTAssertEqual(values.intParams.map(\.name), ["B", "A"])
        XCTAssertEqual(values.intParams.map(\.value), [-2, 0])
        XCTAssertEqual(values.floatParams.map(\.value), [1.25])
        XCTAssertEqual(values.customParams.map(\.value), ["✓"])
        XCTAssertEqual(values.rpcAllParams, wire)
    }

    func testReadAllAllowsEmptyListButRejectsAbsentPayload() throws {
        try withParam {
            XCTAssertEqual(try $0.getAllParams().toBlocking(timeout: 3).single(),
                           Param.AllParams(intParams: [], floatParams: [], customParams: []))
        }
        try withParam(params: nil) {
            XCTAssertThrowsError(try $0.getAllParams().toBlocking(timeout: 3).single()) {
                XCTAssertEqual(($0 as? Param.RuntimeParamError)?.description, "Missing parameter list payload")
            }
        }
    }
}
