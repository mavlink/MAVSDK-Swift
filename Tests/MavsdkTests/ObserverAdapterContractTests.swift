// Loopback only; all unlisted routes reject. No native server or device activity.
import Foundation
import GRPC
import NIO
import RxBlocking
import RxSwift
import SwiftProtobuf
import XCTest
@testable import Mavsdk

private final class ObserverFixturePlan {
    let method: String
    let request: Data
    let replies: [Data]

    init(method: String, request: Data, replies: [Data]) {
        self.method = method
        self.request = request
        self.replies = replies
    }

    func handle<Request: SwiftProtobuf.Message, Reply: SwiftProtobuf.Message>(
        _ method: String, request observed: Request, context: StreamingResponseCallContext<Reply>
    ) -> EventLoopFuture<GRPCStatus> {
        guard method == self.method else {
            return context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
        }
        do {
            guard try observed.serializedData() == self.request else {
                return context.eventLoop.makeFailedFuture(GRPCStatus(code: .invalidArgument))
            }
            let replies = try self.replies.map { try Reply(serializedData: $0) }
            return replies.reduce(context.eventLoop.makeSucceededFuture(())) { tail, reply in
                tail.flatMap { context.sendResponse(reply) }
            }.map { .ok }
        } catch {
            return context.eventLoop.makeFailedFuture(error)
        }
    }
}

private final class LocalCameraObserver: Mavsdk_Rpc_Camera_CameraServiceProvider {
    let interceptors: Mavsdk_Rpc_Camera_CameraServiceServerInterceptorFactoryProtocol? = nil
    private let plan: ObserverFixturePlan
    init(_ plan: ObserverFixturePlan) { self.plan = plan }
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
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
    func subscribeMode(request: Mavsdk_Rpc_Camera_SubscribeModeRequest, context: StreamingResponseCallContext<Mavsdk_Rpc_Camera_ModeResponse>) -> EventLoopFuture<GRPCStatus> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
    func subscribeCameraList(request: Mavsdk_Rpc_Camera_SubscribeCameraListRequest, context: StreamingResponseCallContext<Mavsdk_Rpc_Camera_CameraListResponse>) -> EventLoopFuture<GRPCStatus> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
    func subscribeVideoStreamInfo(request: Mavsdk_Rpc_Camera_SubscribeVideoStreamInfoRequest, context: StreamingResponseCallContext<Mavsdk_Rpc_Camera_VideoStreamInfoResponse>) -> EventLoopFuture<GRPCStatus> {
        plan.handle("subscribeVideoStreamInfo", request: request, context: context)
    }
    func subscribeCaptureInfo(request: Mavsdk_Rpc_Camera_SubscribeCaptureInfoRequest, context: StreamingResponseCallContext<Mavsdk_Rpc_Camera_CaptureInfoResponse>) -> EventLoopFuture<GRPCStatus> {
        plan.handle("subscribeCaptureInfo", request: request, context: context)
    }
    func subscribeStorage(request: Mavsdk_Rpc_Camera_SubscribeStorageRequest, context: StreamingResponseCallContext<Mavsdk_Rpc_Camera_StorageResponse>) -> EventLoopFuture<GRPCStatus> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
    func subscribeCurrentSettings(request: Mavsdk_Rpc_Camera_SubscribeCurrentSettingsRequest, context: StreamingResponseCallContext<Mavsdk_Rpc_Camera_CurrentSettingsResponse>) -> EventLoopFuture<GRPCStatus> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
    func subscribePossibleSettingOptions(request: Mavsdk_Rpc_Camera_SubscribePossibleSettingOptionsRequest, context: StreamingResponseCallContext<Mavsdk_Rpc_Camera_PossibleSettingOptionsResponse>) -> EventLoopFuture<GRPCStatus> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
    func setSetting(request: Mavsdk_Rpc_Camera_SetSettingRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_Camera_SetSettingResponse> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
    func getSetting(request: Mavsdk_Rpc_Camera_GetSettingRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_Camera_GetSettingResponse> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
    func formatStorage(request: Mavsdk_Rpc_Camera_FormatStorageRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_Camera_FormatStorageResponse> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
    func selectCamera(request: Mavsdk_Rpc_Camera_SelectCameraRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_Camera_SelectCameraResponse> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
}

private final class LocalComponentInformationObserver: Mavsdk_Rpc_ComponentInformation_ComponentInformationServiceProvider {
    let interceptors: Mavsdk_Rpc_ComponentInformation_ComponentInformationServiceServerInterceptorFactoryProtocol? = nil
    private let plan: ObserverFixturePlan
    init(_ plan: ObserverFixturePlan) { self.plan = plan }
    func accessFloatParams(request: Mavsdk_Rpc_ComponentInformation_AccessFloatParamsRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_ComponentInformation_AccessFloatParamsResponse> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
    func subscribeFloatParam(request: Mavsdk_Rpc_ComponentInformation_SubscribeFloatParamRequest, context: StreamingResponseCallContext<Mavsdk_Rpc_ComponentInformation_FloatParamResponse>) -> EventLoopFuture<GRPCStatus> {
        plan.handle("subscribeFloatParam", request: request, context: context)
    }
}

private final class LocalComponentInformationServerObserver: Mavsdk_Rpc_ComponentInformationServer_ComponentInformationServerServiceProvider {
    let interceptors: Mavsdk_Rpc_ComponentInformationServer_ComponentInformationServerServiceServerInterceptorFactoryProtocol? = nil
    private let plan: ObserverFixturePlan
    init(_ plan: ObserverFixturePlan) { self.plan = plan }
    func provideFloatParam(request: Mavsdk_Rpc_ComponentInformationServer_ProvideFloatParamRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_ComponentInformationServer_ProvideFloatParamResponse> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
    func subscribeFloatParam(request: Mavsdk_Rpc_ComponentInformationServer_SubscribeFloatParamRequest, context: StreamingResponseCallContext<Mavsdk_Rpc_ComponentInformationServer_FloatParamResponse>) -> EventLoopFuture<GRPCStatus> {
        plan.handle("subscribeFloatParam", request: request, context: context)
    }
}

private final class LocalGimbalObserver: Mavsdk_Rpc_Gimbal_GimbalServiceProvider {
    let interceptors: Mavsdk_Rpc_Gimbal_GimbalServiceServerInterceptorFactoryProtocol? = nil
    private let plan: ObserverFixturePlan
    init(_ plan: ObserverFixturePlan) { self.plan = plan }
    func setPitchAndYaw(request: Mavsdk_Rpc_Gimbal_SetPitchAndYawRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_Gimbal_SetPitchAndYawResponse> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
    func setPitchRateAndYawRate(request: Mavsdk_Rpc_Gimbal_SetPitchRateAndYawRateRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_Gimbal_SetPitchRateAndYawRateResponse> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
    func setMode(request: Mavsdk_Rpc_Gimbal_SetModeRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_Gimbal_SetModeResponse> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
    func setRoiLocation(request: Mavsdk_Rpc_Gimbal_SetRoiLocationRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_Gimbal_SetRoiLocationResponse> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
    func takeControl(request: Mavsdk_Rpc_Gimbal_TakeControlRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_Gimbal_TakeControlResponse> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
    func releaseControl(request: Mavsdk_Rpc_Gimbal_ReleaseControlRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_Gimbal_ReleaseControlResponse> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
    func subscribeControl(request: Mavsdk_Rpc_Gimbal_SubscribeControlRequest, context: StreamingResponseCallContext<Mavsdk_Rpc_Gimbal_ControlResponse>) -> EventLoopFuture<GRPCStatus> {
        plan.handle("subscribeControl", request: request, context: context)
    }
}

private final class LocalMissionObserver: Mavsdk_Rpc_Mission_MissionServiceProvider {
    let interceptors: Mavsdk_Rpc_Mission_MissionServiceServerInterceptorFactoryProtocol? = nil
    private let plan: ObserverFixturePlan
    init(_ plan: ObserverFixturePlan) { self.plan = plan }
    func uploadMission(request: Mavsdk_Rpc_Mission_UploadMissionRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_Mission_UploadMissionResponse> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
    func subscribeUploadMissionWithProgress(request: Mavsdk_Rpc_Mission_SubscribeUploadMissionWithProgressRequest, context: StreamingResponseCallContext<Mavsdk_Rpc_Mission_UploadMissionWithProgressResponse>) -> EventLoopFuture<GRPCStatus> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
    func cancelMissionUpload(request: Mavsdk_Rpc_Mission_CancelMissionUploadRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_Mission_CancelMissionUploadResponse> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
    func downloadMission(request: Mavsdk_Rpc_Mission_DownloadMissionRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_Mission_DownloadMissionResponse> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
    func subscribeDownloadMissionWithProgress(request: Mavsdk_Rpc_Mission_SubscribeDownloadMissionWithProgressRequest, context: StreamingResponseCallContext<Mavsdk_Rpc_Mission_DownloadMissionWithProgressResponse>) -> EventLoopFuture<GRPCStatus> {
        plan.handle("subscribeDownloadMissionWithProgress", request: request, context: context)
    }
    func cancelMissionDownload(request: Mavsdk_Rpc_Mission_CancelMissionDownloadRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_Mission_CancelMissionDownloadResponse> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
    func startMission(request: Mavsdk_Rpc_Mission_StartMissionRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_Mission_StartMissionResponse> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
    func pauseMission(request: Mavsdk_Rpc_Mission_PauseMissionRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_Mission_PauseMissionResponse> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
    func clearMission(request: Mavsdk_Rpc_Mission_ClearMissionRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_Mission_ClearMissionResponse> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
    func setCurrentMissionItem(request: Mavsdk_Rpc_Mission_SetCurrentMissionItemRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_Mission_SetCurrentMissionItemResponse> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
    func isMissionFinished(request: Mavsdk_Rpc_Mission_IsMissionFinishedRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_Mission_IsMissionFinishedResponse> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
    func subscribeMissionProgress(request: Mavsdk_Rpc_Mission_SubscribeMissionProgressRequest, context: StreamingResponseCallContext<Mavsdk_Rpc_Mission_MissionProgressResponse>) -> EventLoopFuture<GRPCStatus> {
        plan.handle("subscribeMissionProgress", request: request, context: context)
    }
    func getReturnToLaunchAfterMission(request: Mavsdk_Rpc_Mission_GetReturnToLaunchAfterMissionRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_Mission_GetReturnToLaunchAfterMissionResponse> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
    func setReturnToLaunchAfterMission(request: Mavsdk_Rpc_Mission_SetReturnToLaunchAfterMissionRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_Mission_SetReturnToLaunchAfterMissionResponse> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
}

private final class LocalMissionRawObserver: Mavsdk_Rpc_MissionRaw_MissionRawServiceProvider {
    let interceptors: Mavsdk_Rpc_MissionRaw_MissionRawServiceServerInterceptorFactoryProtocol? = nil
    private let plan: ObserverFixturePlan
    init(_ plan: ObserverFixturePlan) { self.plan = plan }
    func uploadMission(request: Mavsdk_Rpc_MissionRaw_UploadMissionRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_MissionRaw_UploadMissionResponse> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
    func cancelMissionUpload(request: Mavsdk_Rpc_MissionRaw_CancelMissionUploadRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_MissionRaw_CancelMissionUploadResponse> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
    func downloadMission(request: Mavsdk_Rpc_MissionRaw_DownloadMissionRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_MissionRaw_DownloadMissionResponse> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
    func cancelMissionDownload(request: Mavsdk_Rpc_MissionRaw_CancelMissionDownloadRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_MissionRaw_CancelMissionDownloadResponse> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
    func startMission(request: Mavsdk_Rpc_MissionRaw_StartMissionRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_MissionRaw_StartMissionResponse> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
    func pauseMission(request: Mavsdk_Rpc_MissionRaw_PauseMissionRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_MissionRaw_PauseMissionResponse> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
    func clearMission(request: Mavsdk_Rpc_MissionRaw_ClearMissionRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_MissionRaw_ClearMissionResponse> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
    func setCurrentMissionItem(request: Mavsdk_Rpc_MissionRaw_SetCurrentMissionItemRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_MissionRaw_SetCurrentMissionItemResponse> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
    func subscribeMissionProgress(request: Mavsdk_Rpc_MissionRaw_SubscribeMissionProgressRequest, context: StreamingResponseCallContext<Mavsdk_Rpc_MissionRaw_MissionProgressResponse>) -> EventLoopFuture<GRPCStatus> {
        plan.handle("subscribeMissionProgress", request: request, context: context)
    }
    func subscribeMissionChanged(request: Mavsdk_Rpc_MissionRaw_SubscribeMissionChangedRequest, context: StreamingResponseCallContext<Mavsdk_Rpc_MissionRaw_MissionChangedResponse>) -> EventLoopFuture<GRPCStatus> {
        plan.handle("subscribeMissionChanged", request: request, context: context)
    }
    func importQgroundcontrolMission(request: Mavsdk_Rpc_MissionRaw_ImportQgroundcontrolMissionRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_MissionRaw_ImportQgroundcontrolMissionResponse> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
}

private final class LocalTelemetryObserver: Mavsdk_Rpc_Telemetry_TelemetryServiceProvider {
    let interceptors: Mavsdk_Rpc_Telemetry_TelemetryServiceServerInterceptorFactoryProtocol? = nil
    private let plan: ObserverFixturePlan
    init(_ plan: ObserverFixturePlan) { self.plan = plan }
    func subscribePosition(request: Mavsdk_Rpc_Telemetry_SubscribePositionRequest, context: StreamingResponseCallContext<Mavsdk_Rpc_Telemetry_PositionResponse>) -> EventLoopFuture<GRPCStatus> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
    func subscribeHome(request: Mavsdk_Rpc_Telemetry_SubscribeHomeRequest, context: StreamingResponseCallContext<Mavsdk_Rpc_Telemetry_HomeResponse>) -> EventLoopFuture<GRPCStatus> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
    func subscribeInAir(request: Mavsdk_Rpc_Telemetry_SubscribeInAirRequest, context: StreamingResponseCallContext<Mavsdk_Rpc_Telemetry_InAirResponse>) -> EventLoopFuture<GRPCStatus> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
    func subscribeLandedState(request: Mavsdk_Rpc_Telemetry_SubscribeLandedStateRequest, context: StreamingResponseCallContext<Mavsdk_Rpc_Telemetry_LandedStateResponse>) -> EventLoopFuture<GRPCStatus> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
    func subscribeArmed(request: Mavsdk_Rpc_Telemetry_SubscribeArmedRequest, context: StreamingResponseCallContext<Mavsdk_Rpc_Telemetry_ArmedResponse>) -> EventLoopFuture<GRPCStatus> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
    func subscribeVtolState(request: Mavsdk_Rpc_Telemetry_SubscribeVtolStateRequest, context: StreamingResponseCallContext<Mavsdk_Rpc_Telemetry_VtolStateResponse>) -> EventLoopFuture<GRPCStatus> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
    func subscribeAttitudeQuaternion(request: Mavsdk_Rpc_Telemetry_SubscribeAttitudeQuaternionRequest, context: StreamingResponseCallContext<Mavsdk_Rpc_Telemetry_AttitudeQuaternionResponse>) -> EventLoopFuture<GRPCStatus> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
    func subscribeAttitudeEuler(request: Mavsdk_Rpc_Telemetry_SubscribeAttitudeEulerRequest, context: StreamingResponseCallContext<Mavsdk_Rpc_Telemetry_AttitudeEulerResponse>) -> EventLoopFuture<GRPCStatus> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
    func subscribeAttitudeAngularVelocityBody(request: Mavsdk_Rpc_Telemetry_SubscribeAttitudeAngularVelocityBodyRequest, context: StreamingResponseCallContext<Mavsdk_Rpc_Telemetry_AttitudeAngularVelocityBodyResponse>) -> EventLoopFuture<GRPCStatus> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
    func subscribeCameraAttitudeQuaternion(request: Mavsdk_Rpc_Telemetry_SubscribeCameraAttitudeQuaternionRequest, context: StreamingResponseCallContext<Mavsdk_Rpc_Telemetry_CameraAttitudeQuaternionResponse>) -> EventLoopFuture<GRPCStatus> {
        plan.handle("subscribeCameraAttitudeQuaternion", request: request, context: context)
    }
    func subscribeCameraAttitudeEuler(request: Mavsdk_Rpc_Telemetry_SubscribeCameraAttitudeEulerRequest, context: StreamingResponseCallContext<Mavsdk_Rpc_Telemetry_CameraAttitudeEulerResponse>) -> EventLoopFuture<GRPCStatus> {
        plan.handle("subscribeCameraAttitudeEuler", request: request, context: context)
    }
    func subscribeVelocityNed(request: Mavsdk_Rpc_Telemetry_SubscribeVelocityNedRequest, context: StreamingResponseCallContext<Mavsdk_Rpc_Telemetry_VelocityNedResponse>) -> EventLoopFuture<GRPCStatus> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
    func subscribeGpsInfo(request: Mavsdk_Rpc_Telemetry_SubscribeGpsInfoRequest, context: StreamingResponseCallContext<Mavsdk_Rpc_Telemetry_GpsInfoResponse>) -> EventLoopFuture<GRPCStatus> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
    func subscribeRawGps(request: Mavsdk_Rpc_Telemetry_SubscribeRawGpsRequest, context: StreamingResponseCallContext<Mavsdk_Rpc_Telemetry_RawGpsResponse>) -> EventLoopFuture<GRPCStatus> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
    func subscribeBattery(request: Mavsdk_Rpc_Telemetry_SubscribeBatteryRequest, context: StreamingResponseCallContext<Mavsdk_Rpc_Telemetry_BatteryResponse>) -> EventLoopFuture<GRPCStatus> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
    func subscribeFlightMode(request: Mavsdk_Rpc_Telemetry_SubscribeFlightModeRequest, context: StreamingResponseCallContext<Mavsdk_Rpc_Telemetry_FlightModeResponse>) -> EventLoopFuture<GRPCStatus> {
        plan.handle("subscribeFlightMode", request: request, context: context)
    }
    func subscribeHealth(request: Mavsdk_Rpc_Telemetry_SubscribeHealthRequest, context: StreamingResponseCallContext<Mavsdk_Rpc_Telemetry_HealthResponse>) -> EventLoopFuture<GRPCStatus> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
    func subscribeRcStatus(request: Mavsdk_Rpc_Telemetry_SubscribeRcStatusRequest, context: StreamingResponseCallContext<Mavsdk_Rpc_Telemetry_RcStatusResponse>) -> EventLoopFuture<GRPCStatus> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
    func subscribeStatusText(request: Mavsdk_Rpc_Telemetry_SubscribeStatusTextRequest, context: StreamingResponseCallContext<Mavsdk_Rpc_Telemetry_StatusTextResponse>) -> EventLoopFuture<GRPCStatus> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
    func subscribeActuatorControlTarget(request: Mavsdk_Rpc_Telemetry_SubscribeActuatorControlTargetRequest, context: StreamingResponseCallContext<Mavsdk_Rpc_Telemetry_ActuatorControlTargetResponse>) -> EventLoopFuture<GRPCStatus> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
    func subscribeActuatorOutputStatus(request: Mavsdk_Rpc_Telemetry_SubscribeActuatorOutputStatusRequest, context: StreamingResponseCallContext<Mavsdk_Rpc_Telemetry_ActuatorOutputStatusResponse>) -> EventLoopFuture<GRPCStatus> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
    func subscribeOdometry(request: Mavsdk_Rpc_Telemetry_SubscribeOdometryRequest, context: StreamingResponseCallContext<Mavsdk_Rpc_Telemetry_OdometryResponse>) -> EventLoopFuture<GRPCStatus> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
    func subscribePositionVelocityNed(request: Mavsdk_Rpc_Telemetry_SubscribePositionVelocityNedRequest, context: StreamingResponseCallContext<Mavsdk_Rpc_Telemetry_PositionVelocityNedResponse>) -> EventLoopFuture<GRPCStatus> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
    func subscribeGroundTruth(request: Mavsdk_Rpc_Telemetry_SubscribeGroundTruthRequest, context: StreamingResponseCallContext<Mavsdk_Rpc_Telemetry_GroundTruthResponse>) -> EventLoopFuture<GRPCStatus> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
    func subscribeFixedwingMetrics(request: Mavsdk_Rpc_Telemetry_SubscribeFixedwingMetricsRequest, context: StreamingResponseCallContext<Mavsdk_Rpc_Telemetry_FixedwingMetricsResponse>) -> EventLoopFuture<GRPCStatus> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
    func subscribeImu(request: Mavsdk_Rpc_Telemetry_SubscribeImuRequest, context: StreamingResponseCallContext<Mavsdk_Rpc_Telemetry_ImuResponse>) -> EventLoopFuture<GRPCStatus> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
    func subscribeScaledImu(request: Mavsdk_Rpc_Telemetry_SubscribeScaledImuRequest, context: StreamingResponseCallContext<Mavsdk_Rpc_Telemetry_ScaledImuResponse>) -> EventLoopFuture<GRPCStatus> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
    func subscribeRawImu(request: Mavsdk_Rpc_Telemetry_SubscribeRawImuRequest, context: StreamingResponseCallContext<Mavsdk_Rpc_Telemetry_RawImuResponse>) -> EventLoopFuture<GRPCStatus> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
    func subscribeHealthAllOk(request: Mavsdk_Rpc_Telemetry_SubscribeHealthAllOkRequest, context: StreamingResponseCallContext<Mavsdk_Rpc_Telemetry_HealthAllOkResponse>) -> EventLoopFuture<GRPCStatus> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
    func subscribeUnixEpochTime(request: Mavsdk_Rpc_Telemetry_SubscribeUnixEpochTimeRequest, context: StreamingResponseCallContext<Mavsdk_Rpc_Telemetry_UnixEpochTimeResponse>) -> EventLoopFuture<GRPCStatus> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
    func subscribeDistanceSensor(request: Mavsdk_Rpc_Telemetry_SubscribeDistanceSensorRequest, context: StreamingResponseCallContext<Mavsdk_Rpc_Telemetry_DistanceSensorResponse>) -> EventLoopFuture<GRPCStatus> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
    func subscribeScaledPressure(request: Mavsdk_Rpc_Telemetry_SubscribeScaledPressureRequest, context: StreamingResponseCallContext<Mavsdk_Rpc_Telemetry_ScaledPressureResponse>) -> EventLoopFuture<GRPCStatus> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
    func subscribeHeading(request: Mavsdk_Rpc_Telemetry_SubscribeHeadingRequest, context: StreamingResponseCallContext<Mavsdk_Rpc_Telemetry_HeadingResponse>) -> EventLoopFuture<GRPCStatus> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
    func setRatePosition(request: Mavsdk_Rpc_Telemetry_SetRatePositionRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_Telemetry_SetRatePositionResponse> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
    func setRateHome(request: Mavsdk_Rpc_Telemetry_SetRateHomeRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_Telemetry_SetRateHomeResponse> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
    func setRateInAir(request: Mavsdk_Rpc_Telemetry_SetRateInAirRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_Telemetry_SetRateInAirResponse> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
    func setRateLandedState(request: Mavsdk_Rpc_Telemetry_SetRateLandedStateRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_Telemetry_SetRateLandedStateResponse> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
    func setRateVtolState(request: Mavsdk_Rpc_Telemetry_SetRateVtolStateRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_Telemetry_SetRateVtolStateResponse> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
    func setRateAttitude(request: Mavsdk_Rpc_Telemetry_SetRateAttitudeRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_Telemetry_SetRateAttitudeResponse> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
    func setRateCameraAttitude(request: Mavsdk_Rpc_Telemetry_SetRateCameraAttitudeRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_Telemetry_SetRateCameraAttitudeResponse> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
    func setRateVelocityNed(request: Mavsdk_Rpc_Telemetry_SetRateVelocityNedRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_Telemetry_SetRateVelocityNedResponse> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
    func setRateGpsInfo(request: Mavsdk_Rpc_Telemetry_SetRateGpsInfoRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_Telemetry_SetRateGpsInfoResponse> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
    func setRateBattery(request: Mavsdk_Rpc_Telemetry_SetRateBatteryRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_Telemetry_SetRateBatteryResponse> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
    func setRateRcStatus(request: Mavsdk_Rpc_Telemetry_SetRateRcStatusRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_Telemetry_SetRateRcStatusResponse> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
    func setRateActuatorControlTarget(request: Mavsdk_Rpc_Telemetry_SetRateActuatorControlTargetRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_Telemetry_SetRateActuatorControlTargetResponse> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
    func setRateActuatorOutputStatus(request: Mavsdk_Rpc_Telemetry_SetRateActuatorOutputStatusRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_Telemetry_SetRateActuatorOutputStatusResponse> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
    func setRateOdometry(request: Mavsdk_Rpc_Telemetry_SetRateOdometryRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_Telemetry_SetRateOdometryResponse> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
    func setRatePositionVelocityNed(request: Mavsdk_Rpc_Telemetry_SetRatePositionVelocityNedRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_Telemetry_SetRatePositionVelocityNedResponse> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
    func setRateGroundTruth(request: Mavsdk_Rpc_Telemetry_SetRateGroundTruthRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_Telemetry_SetRateGroundTruthResponse> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
    func setRateFixedwingMetrics(request: Mavsdk_Rpc_Telemetry_SetRateFixedwingMetricsRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_Telemetry_SetRateFixedwingMetricsResponse> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
    func setRateImu(request: Mavsdk_Rpc_Telemetry_SetRateImuRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_Telemetry_SetRateImuResponse> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
    func setRateScaledImu(request: Mavsdk_Rpc_Telemetry_SetRateScaledImuRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_Telemetry_SetRateScaledImuResponse> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
    func setRateRawImu(request: Mavsdk_Rpc_Telemetry_SetRateRawImuRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_Telemetry_SetRateRawImuResponse> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
    func setRateUnixEpochTime(request: Mavsdk_Rpc_Telemetry_SetRateUnixEpochTimeRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_Telemetry_SetRateUnixEpochTimeResponse> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
    func setRateDistanceSensor(request: Mavsdk_Rpc_Telemetry_SetRateDistanceSensorRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_Telemetry_SetRateDistanceSensorResponse> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
    func getGpsGlobalOrigin(request: Mavsdk_Rpc_Telemetry_GetGpsGlobalOriginRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_Telemetry_GetGpsGlobalOriginResponse> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
}

private final class LocalTransponderObserver: Mavsdk_Rpc_Transponder_TransponderServiceProvider {
    let interceptors: Mavsdk_Rpc_Transponder_TransponderServiceServerInterceptorFactoryProtocol? = nil
    private let plan: ObserverFixturePlan
    init(_ plan: ObserverFixturePlan) { self.plan = plan }
    func subscribeTransponder(request: Mavsdk_Rpc_Transponder_SubscribeTransponderRequest, context: StreamingResponseCallContext<Mavsdk_Rpc_Transponder_TransponderResponse>) -> EventLoopFuture<GRPCStatus> {
        plan.handle("subscribeTransponder", request: request, context: context)
    }
    func setRateTransponder(request: Mavsdk_Rpc_Transponder_SetRateTransponderRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_Transponder_SetRateTransponderResponse> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
}

private final class LocalCalibrationObserver: Mavsdk_Rpc_Calibration_CalibrationServiceProvider {
    let interceptors: Mavsdk_Rpc_Calibration_CalibrationServiceServerInterceptorFactoryProtocol? = nil
    private let plan: ObserverFixturePlan
    init(_ plan: ObserverFixturePlan) { self.plan = plan }
    func subscribeCalibrateGyro(request: Mavsdk_Rpc_Calibration_SubscribeCalibrateGyroRequest, context: StreamingResponseCallContext<Mavsdk_Rpc_Calibration_CalibrateGyroResponse>) -> EventLoopFuture<GRPCStatus> {
        plan.handle("subscribeCalibrateGyro", request: request, context: context)
    }
    func subscribeCalibrateAccelerometer(request: Mavsdk_Rpc_Calibration_SubscribeCalibrateAccelerometerRequest, context: StreamingResponseCallContext<Mavsdk_Rpc_Calibration_CalibrateAccelerometerResponse>) -> EventLoopFuture<GRPCStatus> {
        plan.handle("subscribeCalibrateAccelerometer", request: request, context: context)
    }
    func subscribeCalibrateMagnetometer(request: Mavsdk_Rpc_Calibration_SubscribeCalibrateMagnetometerRequest, context: StreamingResponseCallContext<Mavsdk_Rpc_Calibration_CalibrateMagnetometerResponse>) -> EventLoopFuture<GRPCStatus> {
        plan.handle("subscribeCalibrateMagnetometer", request: request, context: context)
    }
    func subscribeCalibrateLevelHorizon(request: Mavsdk_Rpc_Calibration_SubscribeCalibrateLevelHorizonRequest, context: StreamingResponseCallContext<Mavsdk_Rpc_Calibration_CalibrateLevelHorizonResponse>) -> EventLoopFuture<GRPCStatus> {
        plan.handle("subscribeCalibrateLevelHorizon", request: request, context: context)
    }
    func subscribeCalibrateGimbalAccelerometer(request: Mavsdk_Rpc_Calibration_SubscribeCalibrateGimbalAccelerometerRequest, context: StreamingResponseCallContext<Mavsdk_Rpc_Calibration_CalibrateGimbalAccelerometerResponse>) -> EventLoopFuture<GRPCStatus> {
        plan.handle("subscribeCalibrateGimbalAccelerometer", request: request, context: context)
    }
    func cancel(request: Mavsdk_Rpc_Calibration_CancelRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_Calibration_CancelResponse> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
}

private final class LocalFtpObserver: Mavsdk_Rpc_Ftp_FtpServiceProvider {
    let interceptors: Mavsdk_Rpc_Ftp_FtpServiceServerInterceptorFactoryProtocol? = nil
    private let plan: ObserverFixturePlan
    init(_ plan: ObserverFixturePlan) { self.plan = plan }
    func reset(request: Mavsdk_Rpc_Ftp_ResetRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_Ftp_ResetResponse> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }
    func subscribeDownload(request: Mavsdk_Rpc_Ftp_SubscribeDownloadRequest, context: StreamingResponseCallContext<Mavsdk_Rpc_Ftp_DownloadResponse>) -> EventLoopFuture<GRPCStatus> {
        plan.handle("subscribeDownload", request: request, context: context)
    }
    func subscribeUpload(request: Mavsdk_Rpc_Ftp_SubscribeUploadRequest, context: StreamingResponseCallContext<Mavsdk_Rpc_Ftp_UploadResponse>) -> EventLoopFuture<GRPCStatus> {
        plan.handle("subscribeUpload", request: request, context: context)
    }
    func listDirectory(request: Mavsdk_Rpc_Ftp_ListDirectoryRequest, context: StatusOnlyCallContext) -> EventLoopFuture<Mavsdk_Rpc_Ftp_ListDirectoryResponse> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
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

final class ObserverAdapterContractTests: XCTestCase {
    private func verify<Request: SwiftProtobuf.Message, Reply: SwiftProtobuf.Message, Output: Equatable>(
        _ provider: (ObserverFixturePlan) -> CallHandlerProvider, _ method: String,
        request: Request, replies: [Reply], expected: [Output], reject: Reply? = nil,
        errorDescription: ((Error) -> String?)? = nil,
        invoke: (ClientConnection, MultiThreadedEventLoopGroup, Int?) throws -> [Output],
        file: StaticString = #filePath, line: UInt = #line
    ) throws {
        let group = MultiThreadedEventLoopGroup(numberOfThreads: 2)
        defer { try? group.syncShutdownGracefully() }
        let requestBytes = try request.serializedData()
        var sequences = [replies]
        if let reject { sequences.append([reject]) }
        for (index, sequence) in sequences.enumerated() {
            let plan = ObserverFixturePlan(method: method, request: requestBytes,
                                           replies: try sequence.map { try $0.serializedData() })
            let server = try Server.insecure(group: group).withServiceProviders([provider(plan)])
                .bind(host: "127.0.0.1", port: 0).wait()
            defer { _ = try? server.close().wait() }
            let channel = ClientConnection.insecure(group: group)
                .connect(host: "127.0.0.1", port: try XCTUnwrap(server.channel.localAddress?.port))
            defer { _ = try? channel.close().wait() }
            if index == 0 {
                let limit = reject == nil ? expected.count : nil
                XCTAssertEqual(try invoke(channel, group, limit), expected, file: file, line: line)
            } else {
                XCTAssertThrowsError(try invoke(channel, group, nil), file: file, line: line) {
                    XCTAssertEqual(errorDescription?($0), "fixture stream refused", file: file, line: line)
                }
            }
        }
    }
    func testCameraSubscribeVideoStreamInfo() throws {
        let request = Mavsdk_Rpc_Camera_SubscribeVideoStreamInfoRequest()
        var reading = Mavsdk_Rpc_Camera_VideoStreamInfoResponse()
        reading.update.videoStreamInfo.settings.horizontalResolutionPix = 640
        try verify(LocalCameraObserver.init, "subscribeVideoStreamInfo", request: request,
                   replies: [reading], expected: [UInt32(640)]) { channel, group, limit in
            let service = Mavsdk_Rpc_Camera_CameraServiceClient(channel: channel,
                defaultCallOptions: .init(timeLimit: .timeout(.seconds(2))))
            let adapter = Camera(service: service, scheduler: MainScheduler.instance, eventLoopGroup: group)
            return try withExtendedLifetime(adapter) {
                let stream = adapter.videoStreamInfo.map { $0.settings.horizontalResolutionPix }
                return try (limit.map {stream.take($0)} ?? stream).toBlocking(timeout: 3).toArray()
            }
        }
    }

    func testCameraSubscribeCaptureInfo() throws {
        let request = Mavsdk_Rpc_Camera_SubscribeCaptureInfoRequest()
        var reading = Mavsdk_Rpc_Camera_CaptureInfoResponse()
        reading.captureInfo.index = 42
        try verify(LocalCameraObserver.init, "subscribeCaptureInfo", request: request,
                   replies: [reading], expected: [Int32(42)]) { channel, group, limit in
            let service = Mavsdk_Rpc_Camera_CameraServiceClient(channel: channel,
                defaultCallOptions: .init(timeLimit: .timeout(.seconds(2))))
            let adapter = Camera(service: service, scheduler: MainScheduler.instance, eventLoopGroup: group)
            return try withExtendedLifetime(adapter) {
                let stream = adapter.captureInfo.map(\.index)
                return try (limit.map {stream.take($0)} ?? stream).toBlocking(timeout: 3).toArray()
            }
        }
    }

    func testComponentInformationSubscribeFloatParam() throws {
        let request = Mavsdk_Rpc_ComponentInformation_SubscribeFloatParamRequest()
        var reading = Mavsdk_Rpc_ComponentInformation_FloatParamResponse()
        reading.paramUpdate.name = "mic-check"
        try verify(LocalComponentInformationObserver.init, "subscribeFloatParam", request: request,
                   replies: [reading], expected: ["mic-check"]) { channel, group, limit in
            let service = Mavsdk_Rpc_ComponentInformation_ComponentInformationServiceClient(channel: channel,
                defaultCallOptions: .init(timeLimit: .timeout(.seconds(2))))
            let adapter = ComponentInformation(service: service, scheduler: MainScheduler.instance, eventLoopGroup: group)
            return try withExtendedLifetime(adapter) {
                let stream = adapter.floatParam.map(\.name)
                return try (limit.map {stream.take($0)} ?? stream).toBlocking(timeout: 3).toArray()
            }
        }
    }

    func testComponentInformationServerSubscribeFloatParam() throws {
        let request = Mavsdk_Rpc_ComponentInformationServer_SubscribeFloatParamRequest()
        var reading = Mavsdk_Rpc_ComponentInformationServer_FloatParamResponse()
        reading.paramUpdate.name = "mic-check"
        try verify(LocalComponentInformationServerObserver.init, "subscribeFloatParam", request: request,
                   replies: [reading], expected: ["mic-check"]) { channel, group, limit in
            let service = Mavsdk_Rpc_ComponentInformationServer_ComponentInformationServerServiceClient(channel: channel,
                defaultCallOptions: .init(timeLimit: .timeout(.seconds(2))))
            let adapter = ComponentInformationServer(service: service, scheduler: MainScheduler.instance, eventLoopGroup: group)
            return try withExtendedLifetime(adapter) {
                let stream = adapter.floatParam.map(\.name)
                return try (limit.map {stream.take($0)} ?? stream).toBlocking(timeout: 3).toArray()
            }
        }
    }

    func testGimbalSubscribeControl() throws {
        let request = Mavsdk_Rpc_Gimbal_SubscribeControlRequest()
        var reading = Mavsdk_Rpc_Gimbal_ControlResponse()
        reading.controlStatus.controlMode = .secondary
        reading.controlStatus.gimbalID = 42
        try verify(LocalGimbalObserver.init, "subscribeControl", request: request,
                   replies: [reading], expected: [true]) { channel, group, limit in
            let service = Mavsdk_Rpc_Gimbal_GimbalServiceClient(channel: channel,
                defaultCallOptions: .init(timeLimit: .timeout(.seconds(2))))
            let adapter = Gimbal(service: service, scheduler: MainScheduler.instance, eventLoopGroup: group)
            return try withExtendedLifetime(adapter) {
                let stream = adapter.control.map { $0.controlMode == .secondary && $0.gimbalID == 42 }
                return try (limit.map {stream.take($0)} ?? stream).toBlocking(timeout: 3).toArray()
            }
        }
    }

    func testMissionSubscribeMissionProgress() throws {
        let request = Mavsdk_Rpc_Mission_SubscribeMissionProgressRequest()
        var reading = Mavsdk_Rpc_Mission_MissionProgressResponse()
        reading.missionProgress.current = 7
        try verify(LocalMissionObserver.init, "subscribeMissionProgress", request: request,
                   replies: [reading], expected: [Int32(7)]) { channel, group, limit in
            let service = Mavsdk_Rpc_Mission_MissionServiceClient(channel: channel,
                defaultCallOptions: .init(timeLimit: .timeout(.seconds(2))))
            let adapter = Mission(service: service, scheduler: MainScheduler.instance, eventLoopGroup: group)
            return try withExtendedLifetime(adapter) {
                let stream = adapter.missionProgress.map(\.current)
                return try (limit.map {stream.take($0)} ?? stream).toBlocking(timeout: 3).toArray()
            }
        }
    }

    func testMissionRawSubscribeMissionProgress() throws {
        let request = Mavsdk_Rpc_MissionRaw_SubscribeMissionProgressRequest()
        var reading = Mavsdk_Rpc_MissionRaw_MissionProgressResponse()
        reading.missionProgress.current = 9
        try verify(LocalMissionRawObserver.init, "subscribeMissionProgress", request: request,
                   replies: [reading], expected: [Int32(9)]) { channel, group, limit in
            let service = Mavsdk_Rpc_MissionRaw_MissionRawServiceClient(channel: channel,
                defaultCallOptions: .init(timeLimit: .timeout(.seconds(2))))
            let adapter = MissionRaw(service: service, scheduler: MainScheduler.instance, eventLoopGroup: group)
            return try withExtendedLifetime(adapter) {
                let stream = adapter.missionProgress.map(\.current)
                return try (limit.map {stream.take($0)} ?? stream).toBlocking(timeout: 3).toArray()
            }
        }
    }

    func testMissionRawSubscribeMissionChanged() throws {
        let request = Mavsdk_Rpc_MissionRaw_SubscribeMissionChangedRequest()
        var reading = Mavsdk_Rpc_MissionRaw_MissionChangedResponse()
        reading.missionChanged = true
        try verify(LocalMissionRawObserver.init, "subscribeMissionChanged", request: request,
                   replies: [reading], expected: [true]) { channel, group, limit in
            let service = Mavsdk_Rpc_MissionRaw_MissionRawServiceClient(channel: channel,
                defaultCallOptions: .init(timeLimit: .timeout(.seconds(2))))
            let adapter = MissionRaw(service: service, scheduler: MainScheduler.instance, eventLoopGroup: group)
            return try withExtendedLifetime(adapter) {
                let stream = adapter.missionChanged
                return try (limit.map {stream.take($0)} ?? stream).toBlocking(timeout: 3).toArray()
            }
        }
    }

    func testTelemetrySubscribeCameraAttitudeQuaternion() throws {
        let request = Mavsdk_Rpc_Telemetry_SubscribeCameraAttitudeQuaternionRequest()
        var reading = Mavsdk_Rpc_Telemetry_AttitudeQuaternionResponse()
        reading.attitudeQuaternion.timestampUs = UInt64.max
        try verify(LocalTelemetryObserver.init, "subscribeCameraAttitudeQuaternion", request: request,
                   replies: [reading], expected: [UInt64.max]) { channel, group, limit in
            let service = Mavsdk_Rpc_Telemetry_TelemetryServiceClient(channel: channel,
                defaultCallOptions: .init(timeLimit: .timeout(.seconds(2))))
            let adapter = Telemetry(service: service, scheduler: MainScheduler.instance, eventLoopGroup: group)
            return try withExtendedLifetime(adapter) {
                let stream = adapter.cameraAttitudeQuaternion.map(\.timestampUs)
                return try (limit.map {stream.take($0)} ?? stream).toBlocking(timeout: 3).toArray()
            }
        }
    }

    func testTelemetrySubscribeCameraAttitudeEuler() throws {
        let request = Mavsdk_Rpc_Telemetry_SubscribeCameraAttitudeEulerRequest()
        var reading = Mavsdk_Rpc_Telemetry_AttitudeEulerResponse()
        reading.attitudeEuler.timestampUs = 17
        try verify(LocalTelemetryObserver.init, "subscribeCameraAttitudeEuler", request: request,
                   replies: [reading], expected: [UInt64(17)]) { channel, group, limit in
            let service = Mavsdk_Rpc_Telemetry_TelemetryServiceClient(channel: channel,
                defaultCallOptions: .init(timeLimit: .timeout(.seconds(2))))
            let adapter = Telemetry(service: service, scheduler: MainScheduler.instance, eventLoopGroup: group)
            return try withExtendedLifetime(adapter) {
                let stream = adapter.cameraAttitudeEuler.map(\.timestampUs)
                return try (limit.map {stream.take($0)} ?? stream).toBlocking(timeout: 3).toArray()
            }
        }
    }

    func testTelemetrySubscribeFlightMode() throws {
        let request = Mavsdk_Rpc_Telemetry_SubscribeFlightModeRequest()
        var reading = Mavsdk_Rpc_Telemetry_FlightModeResponse()
        reading.flightMode = .hold
        try verify(LocalTelemetryObserver.init, "subscribeFlightMode", request: request,
                   replies: [reading], expected: [true]) { channel, group, limit in
            let service = Mavsdk_Rpc_Telemetry_TelemetryServiceClient(channel: channel,
                defaultCallOptions: .init(timeLimit: .timeout(.seconds(2))))
            let adapter = Telemetry(service: service, scheduler: MainScheduler.instance, eventLoopGroup: group)
            return try withExtendedLifetime(adapter) {
                let stream = adapter.flightMode.map { $0 == .hold }
                return try (limit.map {stream.take($0)} ?? stream).toBlocking(timeout: 3).toArray()
            }
        }
    }

    func testTransponderSubscribeTransponder() throws {
        let request = Mavsdk_Rpc_Transponder_SubscribeTransponderRequest()
        var reading = Mavsdk_Rpc_Transponder_TransponderResponse()
        reading.transponder.altitudeType = .geometric; reading.transponder.callsign = "FIXTURE"
        try verify(LocalTransponderObserver.init, "subscribeTransponder", request: request,
                   replies: [reading], expected: [true]) { channel, group, limit in
            let service = Mavsdk_Rpc_Transponder_TransponderServiceClient(channel: channel,
                defaultCallOptions: .init(timeLimit: .timeout(.seconds(2))))
            let adapter = Transponder(service: service, scheduler: MainScheduler.instance, eventLoopGroup: group)
            return try withExtendedLifetime(adapter) {
                let stream = adapter.transponder.map { $0.altitudeType == .geometric && $0.callsign == "FIXTURE" }
                return try (limit.map {stream.take($0)} ?? stream).toBlocking(timeout: 3).toArray()
            }
        }
    }

    func testCalibrationSubscribeCalibrateGyro() throws {
        let request = Mavsdk_Rpc_Calibration_SubscribeCalibrateGyroRequest()
        var reading = Mavsdk_Rpc_Calibration_CalibrateGyroResponse()
        reading.progressData.progress = 0.25; reading.progressData.hasProgress_p = true
        reading.calibrationResult.result = .next
        var done = Mavsdk_Rpc_Calibration_CalibrateGyroResponse()
        done.calibrationResult.result = .success
        var denied = Mavsdk_Rpc_Calibration_CalibrateGyroResponse()
        denied.calibrationResult.result = .UNRECOGNIZED(654)
        denied.calibrationResult.resultStr = "fixture stream refused"
        try verify(LocalCalibrationObserver.init, "subscribeCalibrateGyro", request: request,
                   replies: [reading, done], expected: [Float(0.25)], reject: denied,
                   errorDescription: { ($0 as? Calibration.CalibrationError)?.description }) { channel, group, limit in
            let service = Mavsdk_Rpc_Calibration_CalibrationServiceClient(channel: channel,
                defaultCallOptions: .init(timeLimit: .timeout(.seconds(2))))
            let adapter = Calibration(service: service, scheduler: MainScheduler.instance, eventLoopGroup: group)
            return try withExtendedLifetime(adapter) {
                let stream = adapter.calibrateGyro().map(\.progress)
                return try (limit.map {stream.take($0)} ?? stream).toBlocking(timeout: 3).toArray()
            }
        }
    }

    func testCalibrationSubscribeCalibrateAccelerometer() throws {
        let request = Mavsdk_Rpc_Calibration_SubscribeCalibrateAccelerometerRequest()
        var reading = Mavsdk_Rpc_Calibration_CalibrateAccelerometerResponse()
        reading.progressData.progress = 0.25; reading.progressData.hasProgress_p = true
        reading.calibrationResult.result = .next
        var done = Mavsdk_Rpc_Calibration_CalibrateAccelerometerResponse()
        done.calibrationResult.result = .success
        var denied = Mavsdk_Rpc_Calibration_CalibrateAccelerometerResponse()
        denied.calibrationResult.result = .UNRECOGNIZED(654)
        denied.calibrationResult.resultStr = "fixture stream refused"
        try verify(LocalCalibrationObserver.init, "subscribeCalibrateAccelerometer", request: request,
                   replies: [reading, done], expected: [Float(0.25)], reject: denied,
                   errorDescription: { ($0 as? Calibration.CalibrationError)?.description }) { channel, group, limit in
            let service = Mavsdk_Rpc_Calibration_CalibrationServiceClient(channel: channel,
                defaultCallOptions: .init(timeLimit: .timeout(.seconds(2))))
            let adapter = Calibration(service: service, scheduler: MainScheduler.instance, eventLoopGroup: group)
            return try withExtendedLifetime(adapter) {
                let stream = adapter.calibrateAccelerometer().map(\.progress)
                return try (limit.map {stream.take($0)} ?? stream).toBlocking(timeout: 3).toArray()
            }
        }
    }

    func testCalibrationSubscribeCalibrateMagnetometer() throws {
        let request = Mavsdk_Rpc_Calibration_SubscribeCalibrateMagnetometerRequest()
        var reading = Mavsdk_Rpc_Calibration_CalibrateMagnetometerResponse()
        reading.progressData.progress = 0.25; reading.progressData.hasProgress_p = true
        reading.calibrationResult.result = .next
        var done = Mavsdk_Rpc_Calibration_CalibrateMagnetometerResponse()
        done.calibrationResult.result = .success
        var denied = Mavsdk_Rpc_Calibration_CalibrateMagnetometerResponse()
        denied.calibrationResult.result = .UNRECOGNIZED(654)
        denied.calibrationResult.resultStr = "fixture stream refused"
        try verify(LocalCalibrationObserver.init, "subscribeCalibrateMagnetometer", request: request,
                   replies: [reading, done], expected: [Float(0.25)], reject: denied,
                   errorDescription: { ($0 as? Calibration.CalibrationError)?.description }) { channel, group, limit in
            let service = Mavsdk_Rpc_Calibration_CalibrationServiceClient(channel: channel,
                defaultCallOptions: .init(timeLimit: .timeout(.seconds(2))))
            let adapter = Calibration(service: service, scheduler: MainScheduler.instance, eventLoopGroup: group)
            return try withExtendedLifetime(adapter) {
                let stream = adapter.calibrateMagnetometer().map(\.progress)
                return try (limit.map {stream.take($0)} ?? stream).toBlocking(timeout: 3).toArray()
            }
        }
    }

    func testCalibrationSubscribeCalibrateLevelHorizon() throws {
        let request = Mavsdk_Rpc_Calibration_SubscribeCalibrateLevelHorizonRequest()
        var reading = Mavsdk_Rpc_Calibration_CalibrateLevelHorizonResponse()
        reading.progressData.progress = 0.25; reading.progressData.hasProgress_p = true
        reading.calibrationResult.result = .next
        var done = Mavsdk_Rpc_Calibration_CalibrateLevelHorizonResponse()
        done.calibrationResult.result = .success
        var denied = Mavsdk_Rpc_Calibration_CalibrateLevelHorizonResponse()
        denied.calibrationResult.result = .UNRECOGNIZED(654)
        denied.calibrationResult.resultStr = "fixture stream refused"
        try verify(LocalCalibrationObserver.init, "subscribeCalibrateLevelHorizon", request: request,
                   replies: [reading, done], expected: [Float(0.25)], reject: denied,
                   errorDescription: { ($0 as? Calibration.CalibrationError)?.description }) { channel, group, limit in
            let service = Mavsdk_Rpc_Calibration_CalibrationServiceClient(channel: channel,
                defaultCallOptions: .init(timeLimit: .timeout(.seconds(2))))
            let adapter = Calibration(service: service, scheduler: MainScheduler.instance, eventLoopGroup: group)
            return try withExtendedLifetime(adapter) {
                let stream = adapter.calibrateLevelHorizon().map(\.progress)
                return try (limit.map {stream.take($0)} ?? stream).toBlocking(timeout: 3).toArray()
            }
        }
    }

    func testCalibrationSubscribeCalibrateGimbalAccelerometer() throws {
        let request = Mavsdk_Rpc_Calibration_SubscribeCalibrateGimbalAccelerometerRequest()
        var reading = Mavsdk_Rpc_Calibration_CalibrateGimbalAccelerometerResponse()
        reading.progressData.progress = 0.25; reading.progressData.hasProgress_p = true
        reading.calibrationResult.result = .next
        var done = Mavsdk_Rpc_Calibration_CalibrateGimbalAccelerometerResponse()
        done.calibrationResult.result = .success
        var denied = Mavsdk_Rpc_Calibration_CalibrateGimbalAccelerometerResponse()
        denied.calibrationResult.result = .UNRECOGNIZED(654)
        denied.calibrationResult.resultStr = "fixture stream refused"
        try verify(LocalCalibrationObserver.init, "subscribeCalibrateGimbalAccelerometer", request: request,
                   replies: [reading, done], expected: [Float(0.25)], reject: denied,
                   errorDescription: { ($0 as? Calibration.CalibrationError)?.description }) { channel, group, limit in
            let service = Mavsdk_Rpc_Calibration_CalibrationServiceClient(channel: channel,
                defaultCallOptions: .init(timeLimit: .timeout(.seconds(2))))
            let adapter = Calibration(service: service, scheduler: MainScheduler.instance, eventLoopGroup: group)
            return try withExtendedLifetime(adapter) {
                let stream = adapter.calibrateGimbalAccelerometer().map(\.progress)
                return try (limit.map {stream.take($0)} ?? stream).toBlocking(timeout: 3).toArray()
            }
        }
    }

    func testFtpSubscribeDownload() throws {
        var request = Mavsdk_Rpc_Ftp_SubscribeDownloadRequest()
        request.useBurst = true
        request.remoteFilePath = "/fixture/a"; request.localDir = "/fixture/b"
        var reading = Mavsdk_Rpc_Ftp_DownloadResponse()
        reading.progressData.bytesTransferred = 7
        reading.ftpResult.result = .next
        var done = Mavsdk_Rpc_Ftp_DownloadResponse()
        done.ftpResult.result = .success
        var denied = Mavsdk_Rpc_Ftp_DownloadResponse()
        denied.ftpResult.result = .UNRECOGNIZED(654)
        denied.ftpResult.resultStr = "fixture stream refused"
        try verify(LocalFtpObserver.init, "subscribeDownload", request: request,
                   replies: [reading, done], expected: [UInt32(7)], reject: denied,
                   errorDescription: { ($0 as? Ftp.FtpError)?.description }) { channel, group, limit in
            let service = Mavsdk_Rpc_Ftp_FtpServiceClient(channel: channel,
                defaultCallOptions: .init(timeLimit: .timeout(.seconds(2))))
            let adapter = Ftp(service: service, scheduler: MainScheduler.instance, eventLoopGroup: group)
            return try withExtendedLifetime(adapter) {
                let stream = adapter.download(remoteFilePath: "/fixture/a", localDir: "/fixture/b", useBurst: true).map(\.bytesTransferred)
                return try (limit.map {stream.take($0)} ?? stream).toBlocking(timeout: 3).toArray()
            }
        }
    }

    func testFtpSubscribeUpload() throws {
        var request = Mavsdk_Rpc_Ftp_SubscribeUploadRequest()
        request.localFilePath = "/fixture/a"; request.remoteDir = "/fixture/b"
        var reading = Mavsdk_Rpc_Ftp_UploadResponse()
        reading.progressData.bytesTransferred = 7
        reading.ftpResult.result = .next
        var done = Mavsdk_Rpc_Ftp_UploadResponse()
        done.ftpResult.result = .success
        var denied = Mavsdk_Rpc_Ftp_UploadResponse()
        denied.ftpResult.result = .UNRECOGNIZED(654)
        denied.ftpResult.resultStr = "fixture stream refused"
        try verify(LocalFtpObserver.init, "subscribeUpload", request: request,
                   replies: [reading, done], expected: [UInt32(7)], reject: denied,
                   errorDescription: { ($0 as? Ftp.FtpError)?.description }) { channel, group, limit in
            let service = Mavsdk_Rpc_Ftp_FtpServiceClient(channel: channel,
                defaultCallOptions: .init(timeLimit: .timeout(.seconds(2))))
            let adapter = Ftp(service: service, scheduler: MainScheduler.instance, eventLoopGroup: group)
            return try withExtendedLifetime(adapter) {
                let stream = adapter.upload(localFilePath: "/fixture/a", remoteDir: "/fixture/b").map(\.bytesTransferred)
                return try (limit.map {stream.take($0)} ?? stream).toBlocking(timeout: 3).toArray()
            }
        }
    }

    func testMissionSubscribeDownloadMissionWithProgress() throws {
        let request = Mavsdk_Rpc_Mission_SubscribeDownloadMissionWithProgressRequest()
        var reading = Mavsdk_Rpc_Mission_DownloadMissionWithProgressResponse()
        reading.progressData.progress = 0.25
        reading.missionResult.result = .next
        var done = Mavsdk_Rpc_Mission_DownloadMissionWithProgressResponse()
        done.missionResult.result = .success
        var denied = Mavsdk_Rpc_Mission_DownloadMissionWithProgressResponse()
        denied.missionResult.result = .UNRECOGNIZED(654)
        denied.missionResult.resultStr = "fixture stream refused"
        try verify(LocalMissionObserver.init, "subscribeDownloadMissionWithProgress", request: request,
                   replies: [reading, done], expected: [Float(0.25)], reject: denied,
                   errorDescription: { ($0 as? Mission.MissionError)?.description }) { channel, group, limit in
            let service = Mavsdk_Rpc_Mission_MissionServiceClient(channel: channel,
                defaultCallOptions: .init(timeLimit: .timeout(.seconds(2))))
            let adapter = Mission(service: service, scheduler: MainScheduler.instance, eventLoopGroup: group)
            return try withExtendedLifetime(adapter) {
                let stream = adapter.downloadMissionWithProgress().map(\.progress)
                return try (limit.map {stream.take($0)} ?? stream).toBlocking(timeout: 3).toArray()
            }
        }
    }
}
