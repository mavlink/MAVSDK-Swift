// Generated synthetic fixture. Unlisted routes reject every request.
import GRPC
@testable import Mavsdk

final class AsyncInfoFixture: Mavsdk_Rpc_Info_InfoServiceAsyncProvider {
    let interceptors: Mavsdk_Rpc_Info_InfoServiceServerInterceptorFactoryProtocol? = nil

    @Sendable func getIdentification(
      request: Mavsdk_Rpc_Info_GetIdentificationRequest,
      context: GRPCAsyncServerCallContext
    ) async throws -> Mavsdk_Rpc_Info_GetIdentificationResponse {
        return .with { $0.identification.legacyUid = 114 }
    }

    @Sendable func getProduct(
      request: Mavsdk_Rpc_Info_GetProductRequest,
      context: GRPCAsyncServerCallContext
    ) async throws -> Mavsdk_Rpc_Info_GetProductResponse {
        return .with { $0.product.productName = "loopback product" }
    }

    @Sendable func getVersion(
      request: Mavsdk_Rpc_Info_GetVersionRequest,
      context: GRPCAsyncServerCallContext
    ) async throws -> Mavsdk_Rpc_Info_GetVersionResponse {
        return .with { $0.version.osSwMajor = 42 }
    }

    @Sendable func getSpeedFactor(
      request: Mavsdk_Rpc_Info_GetSpeedFactorRequest,
      context: GRPCAsyncServerCallContext
    ) async throws -> Mavsdk_Rpc_Info_GetSpeedFactorResponse {
        return .with { $0.speedFactor = 0.125 }
    }

    @Sendable func subscribeFlightInformation(
      request: Mavsdk_Rpc_Info_SubscribeFlightInformationRequest,
      responseStream: GRPCAsyncResponseStreamWriter<Mavsdk_Rpc_Info_FlightInformationResponse>,
      context: GRPCAsyncServerCallContext
    ) async throws {
        try await responseStream.send(.with { $0.flightInfo.timeBootMs = 11 })
        try await responseStream.send(.with { $0.flightInfo.timeBootMs = 12 })
    }
}

final class AsyncCoreFixture: Mavsdk_Rpc_Core_CoreServiceAsyncProvider {
    let interceptors: Mavsdk_Rpc_Core_CoreServiceServerInterceptorFactoryProtocol? = nil

    @Sendable func subscribeConnectionState(
      request: Mavsdk_Rpc_Core_SubscribeConnectionStateRequest,
      responseStream: GRPCAsyncResponseStreamWriter<Mavsdk_Rpc_Core_ConnectionStateResponse>,
      context: GRPCAsyncServerCallContext
    ) async throws {
        try await responseStream.send(.with { $0.connectionState.isConnected = true })
        try await responseStream.send(.with { $0.connectionState = .init() })
    }

    @Sendable func setMavlinkTimeout(
      request: Mavsdk_Rpc_Core_SetMavlinkTimeoutRequest,
      context: GRPCAsyncServerCallContext
    ) async throws -> Mavsdk_Rpc_Core_SetMavlinkTimeoutResponse {
        throw GRPCStatus(code: .unimplemented)
    }

    @Sendable func feedHeartbeatWatchdog(
      request: Mavsdk_Rpc_Core_FeedHeartbeatWatchdogRequest,
      context: GRPCAsyncServerCallContext
    ) async throws -> Mavsdk_Rpc_Core_FeedHeartbeatWatchdogResponse {
        throw GRPCStatus(code: .unimplemented)
    }

    @Sendable func setHeartbeatWatchdogTimeout(
      request: Mavsdk_Rpc_Core_SetHeartbeatWatchdogTimeoutRequest,
      context: GRPCAsyncServerCallContext
    ) async throws -> Mavsdk_Rpc_Core_SetHeartbeatWatchdogTimeoutResponse {
        throw GRPCStatus(code: .unimplemented)
    }
}

final class AsyncComponentMetadataFixture: Mavsdk_Rpc_ComponentMetadata_ComponentMetadataServiceAsyncProvider {
    let interceptors: Mavsdk_Rpc_ComponentMetadata_ComponentMetadataServiceServerInterceptorFactoryProtocol? = nil

    @Sendable func requestComponent(
      request: Mavsdk_Rpc_ComponentMetadata_RequestComponentRequest,
      context: GRPCAsyncServerCallContext
    ) async throws -> Mavsdk_Rpc_ComponentMetadata_RequestComponentResponse {
        throw GRPCStatus(code: .unimplemented)
    }

    @Sendable func requestAutopilotComponent(
      request: Mavsdk_Rpc_ComponentMetadata_RequestAutopilotComponentRequest,
      context: GRPCAsyncServerCallContext
    ) async throws -> Mavsdk_Rpc_ComponentMetadata_RequestAutopilotComponentResponse {
        throw GRPCStatus(code: .unimplemented)
    }

    @Sendable func subscribeMetadataAvailable(
      request: Mavsdk_Rpc_ComponentMetadata_SubscribeMetadataAvailableRequest,
      responseStream: GRPCAsyncResponseStreamWriter<Mavsdk_Rpc_ComponentMetadata_MetadataAvailableResponse>,
      context: GRPCAsyncServerCallContext
    ) async throws {
        try await responseStream.send(.with { $0.data.compid = 29 })
    }

    @Sendable func getMetadata(
      request: Mavsdk_Rpc_ComponentMetadata_GetMetadataRequest,
      context: GRPCAsyncServerCallContext
    ) async throws -> Mavsdk_Rpc_ComponentMetadata_GetMetadataResponse {
        guard request.compid == 29 else { throw GRPCStatus(code: .notFound) }
        return .with { $0.componentMetadataResult = .init(); $0.response.jsonMetadata = "{\"schema\":2}" }
    }
}

final class AsyncParamFixture: Mavsdk_Rpc_Param_ParamServiceAsyncProvider {
    let interceptors: Mavsdk_Rpc_Param_ParamServiceServerInterceptorFactoryProtocol? = nil

    @Sendable func getParamInt(
      request: Mavsdk_Rpc_Param_GetParamIntRequest,
      context: GRPCAsyncServerCallContext
    ) async throws -> Mavsdk_Rpc_Param_GetParamIntResponse {
        return .with { $0.value = -12 }
    }

    @Sendable func setParamInt(
      request: Mavsdk_Rpc_Param_SetParamIntRequest,
      context: GRPCAsyncServerCallContext
    ) async throws -> Mavsdk_Rpc_Param_SetParamIntResponse {
        throw GRPCStatus(code: .unimplemented)
    }

    @Sendable func getParamFloat(
      request: Mavsdk_Rpc_Param_GetParamFloatRequest,
      context: GRPCAsyncServerCallContext
    ) async throws -> Mavsdk_Rpc_Param_GetParamFloatResponse {
        return .with { $0.value = 1.75 }
    }

    @Sendable func setParamFloat(
      request: Mavsdk_Rpc_Param_SetParamFloatRequest,
      context: GRPCAsyncServerCallContext
    ) async throws -> Mavsdk_Rpc_Param_SetParamFloatResponse {
        throw GRPCStatus(code: .unimplemented)
    }

    @Sendable func getParamCustom(
      request: Mavsdk_Rpc_Param_GetParamCustomRequest,
      context: GRPCAsyncServerCallContext
    ) async throws -> Mavsdk_Rpc_Param_GetParamCustomResponse {
        return .with { $0.value = "fixture 雪" }
    }

    @Sendable func setParamCustom(
      request: Mavsdk_Rpc_Param_SetParamCustomRequest,
      context: GRPCAsyncServerCallContext
    ) async throws -> Mavsdk_Rpc_Param_SetParamCustomResponse {
        throw GRPCStatus(code: .unimplemented)
    }

    @Sendable func getAllParams(
      request: Mavsdk_Rpc_Param_GetAllParamsRequest,
      context: GRPCAsyncServerCallContext
    ) async throws -> Mavsdk_Rpc_Param_GetAllParamsResponse {
        return .with { $0.params = .init() }
    }

    @Sendable func selectComponent(
      request: Mavsdk_Rpc_Param_SelectComponentRequest,
      context: GRPCAsyncServerCallContext
    ) async throws -> Mavsdk_Rpc_Param_SelectComponentResponse {
        throw GRPCStatus(code: .unimplemented)
    }
}

final class AsyncLogFilesFixture: Mavsdk_Rpc_LogFiles_LogFilesServiceAsyncProvider {
    let interceptors: Mavsdk_Rpc_LogFiles_LogFilesServiceServerInterceptorFactoryProtocol? = nil

    @Sendable func getEntries(
      request: Mavsdk_Rpc_LogFiles_GetEntriesRequest,
      context: GRPCAsyncServerCallContext
    ) async throws -> Mavsdk_Rpc_LogFiles_GetEntriesResponse {
        return .with { $0.entries = [.with { $0.id = 17 }] }
    }

    @Sendable func subscribeDownloadLogFile(
      request: Mavsdk_Rpc_LogFiles_SubscribeDownloadLogFileRequest,
      responseStream: GRPCAsyncResponseStreamWriter<Mavsdk_Rpc_LogFiles_DownloadLogFileResponse>,
      context: GRPCAsyncServerCallContext
    ) async throws {
        throw GRPCStatus(code: .unimplemented)
    }

    @Sendable func cancelDownloadLogFile(
      request: Mavsdk_Rpc_LogFiles_CancelDownloadLogFileRequest,
      context: GRPCAsyncServerCallContext
    ) async throws -> Mavsdk_Rpc_LogFiles_CancelDownloadLogFileResponse {
        throw GRPCStatus(code: .unimplemented)
    }

    @Sendable func eraseAllLogFiles(
      request: Mavsdk_Rpc_LogFiles_EraseAllLogFilesRequest,
      context: GRPCAsyncServerCallContext
    ) async throws -> Mavsdk_Rpc_LogFiles_EraseAllLogFilesResponse {
        throw GRPCStatus(code: .unimplemented)
    }
}
