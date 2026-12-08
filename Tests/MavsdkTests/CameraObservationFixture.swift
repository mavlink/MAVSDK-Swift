// Generated test fixture. All other routes return unimplemented.
import GRPC
import NIO
@testable import Mavsdk

final class CameraObservationFixture: Mavsdk_Rpc_Camera_CameraServiceProvider {
    let interceptors: Mavsdk_Rpc_Camera_CameraServiceServerInterceptorFactoryProtocol? = nil
    var status: GRPCStatus = .ok
    var photoComponent: Int32?
    var photoReply = Mavsdk_Rpc_Camera_ListPhotosResponse()
    var photoResponseDelay: TimeAmount?
    var settingReply = Mavsdk_Rpc_Camera_GetSettingResponse()
    var subscribeVideoStreamInfoReplies: [Mavsdk_Rpc_Camera_VideoStreamInfoResponse] = []
    var subscribeCaptureInfoReplies: [Mavsdk_Rpc_Camera_CaptureInfoResponse] = []
    var subscribeStorageReplies: [Mavsdk_Rpc_Camera_StorageResponse] = []
    var subscribeCameraListReplies: [Mavsdk_Rpc_Camera_CameraListResponse] = []
    var subscribeModeReplies: [Mavsdk_Rpc_Camera_ModeResponse] = []
    var subscribeCurrentSettingsReplies: [Mavsdk_Rpc_Camera_CurrentSettingsResponse] = []
    var subscribePossibleSettingOptionsReplies: [Mavsdk_Rpc_Camera_PossibleSettingOptionsResponse] = []

    func prepare(request: Mavsdk_Rpc_Camera_PrepareRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_Camera_PrepareResponse> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }

    func takePhoto(request: Mavsdk_Rpc_Camera_TakePhotoRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_Camera_TakePhotoResponse> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }

    func startPhotoInterval(request: Mavsdk_Rpc_Camera_StartPhotoIntervalRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_Camera_StartPhotoIntervalResponse> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }

    func stopPhotoInterval(request: Mavsdk_Rpc_Camera_StopPhotoIntervalRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_Camera_StopPhotoIntervalResponse> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }

    func startVideo(request: Mavsdk_Rpc_Camera_StartVideoRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_Camera_StartVideoResponse> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }

    func stopVideo(request: Mavsdk_Rpc_Camera_StopVideoRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_Camera_StopVideoResponse> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }

    func startVideoStreaming(request: Mavsdk_Rpc_Camera_StartVideoStreamingRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_Camera_StartVideoStreamingResponse> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }

    func stopVideoStreaming(request: Mavsdk_Rpc_Camera_StopVideoStreamingRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_Camera_StopVideoStreamingResponse> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }

    func setMode(request: Mavsdk_Rpc_Camera_SetModeRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_Camera_SetModeResponse> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }

    func listPhotos(request: Mavsdk_Rpc_Camera_ListPhotosRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_Camera_ListPhotosResponse> {
        guard request.componentID == photoComponent else {
            return context.eventLoop.makeFailedFuture(GRPCStatus(code: .invalidArgument))
        }
        if let delay = photoResponseDelay {
            let reply = photoReply
            return context.eventLoop.scheduleTask(in: delay) { reply }.futureResult
        }
        return context.eventLoop.makeSucceededFuture(photoReply)
    }

    func subscribeMode(request: Mavsdk_Rpc_Camera_SubscribeModeRequest, context: StreamingResponseCallContext<Mavsdk_Rpc_Camera_ModeResponse>) -> EventLoopFuture<GRPCStatus> {
        subscribeModeReplies.reduce(context.eventLoop.makeSucceededFuture(())) { chain, reply in
            chain.flatMap { context.sendResponse(reply) }
        }.map { self.status }
    }

    func subscribeCameraList(request: Mavsdk_Rpc_Camera_SubscribeCameraListRequest, context: StreamingResponseCallContext<Mavsdk_Rpc_Camera_CameraListResponse>) -> EventLoopFuture<GRPCStatus> {
        subscribeCameraListReplies.reduce(context.eventLoop.makeSucceededFuture(())) { chain, reply in
            chain.flatMap { context.sendResponse(reply) }
        }.map { self.status }
    }

    func subscribeVideoStreamInfo(request: Mavsdk_Rpc_Camera_SubscribeVideoStreamInfoRequest, context: StreamingResponseCallContext<Mavsdk_Rpc_Camera_VideoStreamInfoResponse>) -> EventLoopFuture<GRPCStatus> {
        subscribeVideoStreamInfoReplies.reduce(context.eventLoop.makeSucceededFuture(())) { chain, reply in
            chain.flatMap { context.sendResponse(reply) }
        }.map { self.status }
    }

    func subscribeCaptureInfo(request: Mavsdk_Rpc_Camera_SubscribeCaptureInfoRequest, context: StreamingResponseCallContext<Mavsdk_Rpc_Camera_CaptureInfoResponse>) -> EventLoopFuture<GRPCStatus> {
        subscribeCaptureInfoReplies.reduce(context.eventLoop.makeSucceededFuture(())) { chain, reply in
            chain.flatMap { context.sendResponse(reply) }
        }.map { self.status }
    }

    func subscribeStorage(request: Mavsdk_Rpc_Camera_SubscribeStorageRequest, context: StreamingResponseCallContext<Mavsdk_Rpc_Camera_StorageResponse>) -> EventLoopFuture<GRPCStatus> {
        subscribeStorageReplies.reduce(context.eventLoop.makeSucceededFuture(())) { chain, reply in
            chain.flatMap { context.sendResponse(reply) }
        }.map { self.status }
    }

    func subscribeCurrentSettings(request: Mavsdk_Rpc_Camera_SubscribeCurrentSettingsRequest, context: StreamingResponseCallContext<Mavsdk_Rpc_Camera_CurrentSettingsResponse>) -> EventLoopFuture<GRPCStatus> {
        subscribeCurrentSettingsReplies.reduce(context.eventLoop.makeSucceededFuture(())) { chain, reply in
            chain.flatMap { context.sendResponse(reply) }
        }.map { self.status }
    }

    func subscribePossibleSettingOptions(request: Mavsdk_Rpc_Camera_SubscribePossibleSettingOptionsRequest, context: StreamingResponseCallContext<Mavsdk_Rpc_Camera_PossibleSettingOptionsResponse>) -> EventLoopFuture<GRPCStatus> {
        subscribePossibleSettingOptionsReplies.reduce(context.eventLoop.makeSucceededFuture(())) { chain, reply in
            chain.flatMap { context.sendResponse(reply) }
        }.map { self.status }
    }

    func setSetting(request: Mavsdk_Rpc_Camera_SetSettingRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_Camera_SetSettingResponse> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }

    func getSetting(request: Mavsdk_Rpc_Camera_GetSettingRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_Camera_GetSettingResponse> {
        context.eventLoop.makeSucceededFuture(settingReply)
    }

    func formatStorage(request: Mavsdk_Rpc_Camera_FormatStorageRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_Camera_FormatStorageResponse> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }

    func selectCamera(request: Mavsdk_Rpc_Camera_SelectCameraRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_Camera_SelectCameraResponse> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
}
