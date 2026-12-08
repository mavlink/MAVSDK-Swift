// Generated test fixture; all unlisted routes deliberately return unimplemented.
import GRPC
import NIO
@testable import Mavsdk

final class GeneratedTelemetryIndexFixture: Mavsdk_Rpc_Telemetry_TelemetryServiceProvider {
    let interceptors: Mavsdk_Rpc_Telemetry_TelemetryServiceServerInterceptorFactoryProtocol? = nil
    var terminalStatus: GRPCStatus = .ok
    var subscribePositionReplies: [Mavsdk_Rpc_Telemetry_PositionResponse] = []
    var subscribeAttitudeQuaternionReplies: [Mavsdk_Rpc_Telemetry_AttitudeQuaternionResponse] = []
    var subscribeAttitudeEulerReplies: [Mavsdk_Rpc_Telemetry_AttitudeEulerResponse] = []
    var subscribeAttitudeAngularVelocityBodyReplies: [Mavsdk_Rpc_Telemetry_AttitudeAngularVelocityBodyResponse] = []
    var subscribeGpsInfoReplies: [Mavsdk_Rpc_Telemetry_GpsInfoResponse] = []
    var subscribeHeadingReplies: [Mavsdk_Rpc_Telemetry_HeadingResponse] = []
    var subscribeOdometryReplies: [Mavsdk_Rpc_Telemetry_OdometryResponse] = []
    var subscribePositionVelocityNedReplies: [Mavsdk_Rpc_Telemetry_PositionVelocityNedResponse] = []
    var subscribeInAirReplies: [Mavsdk_Rpc_Telemetry_InAirResponse] = []
    var subscribeArmedReplies: [Mavsdk_Rpc_Telemetry_ArmedResponse] = []
    var subscribeLandedStateReplies: [Mavsdk_Rpc_Telemetry_LandedStateResponse] = []
    var subscribeVtolStateReplies: [Mavsdk_Rpc_Telemetry_VtolStateResponse] = []
    var subscribeRawGpsReplies: [Mavsdk_Rpc_Telemetry_RawGpsResponse] = []
    var subscribeFixedwingMetricsReplies: [Mavsdk_Rpc_Telemetry_FixedwingMetricsResponse] = []
    var subscribeGroundTruthReplies: [Mavsdk_Rpc_Telemetry_GroundTruthResponse] = []
    var subscribeDistanceSensorReplies: [Mavsdk_Rpc_Telemetry_DistanceSensorResponse] = []
    var subscribeImuReplies: [Mavsdk_Rpc_Telemetry_ImuResponse] = []
    var subscribeScaledImuReplies: [Mavsdk_Rpc_Telemetry_ScaledImuResponse] = []
    var subscribeRawImuReplies: [Mavsdk_Rpc_Telemetry_RawImuResponse] = []
    var subscribeRcStatusReplies: [Mavsdk_Rpc_Telemetry_RcStatusResponse] = []
    var subscribeVelocityNedReplies: [Mavsdk_Rpc_Telemetry_VelocityNedResponse] = []
    var subscribeHealthAllOkReplies: [Mavsdk_Rpc_Telemetry_HealthAllOkResponse] = []

    func subscribePosition(request: Mavsdk_Rpc_Telemetry_SubscribePositionRequest, context: StreamingResponseCallContext<Mavsdk_Rpc_Telemetry_PositionResponse>) -> EventLoopFuture<GRPCStatus> {
        subscribePositionReplies.reduce(context.eventLoop.makeSucceededFuture(())) { chain, reply in
            chain.flatMap { context.sendResponse(reply) }
        }.map { self.terminalStatus }
    }

    func subscribeHome(request: Mavsdk_Rpc_Telemetry_SubscribeHomeRequest, context: StreamingResponseCallContext<Mavsdk_Rpc_Telemetry_HomeResponse>) -> EventLoopFuture<GRPCStatus> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }

    func subscribeInAir(request: Mavsdk_Rpc_Telemetry_SubscribeInAirRequest, context: StreamingResponseCallContext<Mavsdk_Rpc_Telemetry_InAirResponse>) -> EventLoopFuture<GRPCStatus> {
        subscribeInAirReplies.reduce(context.eventLoop.makeSucceededFuture(())) { chain, reply in
            chain.flatMap { context.sendResponse(reply) }
        }.map { self.terminalStatus }
    }

    func subscribeLandedState(request: Mavsdk_Rpc_Telemetry_SubscribeLandedStateRequest, context: StreamingResponseCallContext<Mavsdk_Rpc_Telemetry_LandedStateResponse>) -> EventLoopFuture<GRPCStatus> {
        subscribeLandedStateReplies.reduce(context.eventLoop.makeSucceededFuture(())) { chain, reply in
            chain.flatMap { context.sendResponse(reply) }
        }.map { self.terminalStatus }
    }

    func subscribeArmed(request: Mavsdk_Rpc_Telemetry_SubscribeArmedRequest, context: StreamingResponseCallContext<Mavsdk_Rpc_Telemetry_ArmedResponse>) -> EventLoopFuture<GRPCStatus> {
        subscribeArmedReplies.reduce(context.eventLoop.makeSucceededFuture(())) { chain, reply in
            chain.flatMap { context.sendResponse(reply) }
        }.map { self.terminalStatus }
    }

    func subscribeVtolState(request: Mavsdk_Rpc_Telemetry_SubscribeVtolStateRequest, context: StreamingResponseCallContext<Mavsdk_Rpc_Telemetry_VtolStateResponse>) -> EventLoopFuture<GRPCStatus> {
        subscribeVtolStateReplies.reduce(context.eventLoop.makeSucceededFuture(())) { chain, reply in
            chain.flatMap { context.sendResponse(reply) }
        }.map { self.terminalStatus }
    }

    func subscribeAttitudeQuaternion(request: Mavsdk_Rpc_Telemetry_SubscribeAttitudeQuaternionRequest, context: StreamingResponseCallContext<Mavsdk_Rpc_Telemetry_AttitudeQuaternionResponse>) -> EventLoopFuture<GRPCStatus> {
        subscribeAttitudeQuaternionReplies.reduce(context.eventLoop.makeSucceededFuture(())) { chain, reply in
            chain.flatMap { context.sendResponse(reply) }
        }.map { self.terminalStatus }
    }

    func subscribeAttitudeEuler(request: Mavsdk_Rpc_Telemetry_SubscribeAttitudeEulerRequest, context: StreamingResponseCallContext<Mavsdk_Rpc_Telemetry_AttitudeEulerResponse>) -> EventLoopFuture<GRPCStatus> {
        subscribeAttitudeEulerReplies.reduce(context.eventLoop.makeSucceededFuture(())) { chain, reply in
            chain.flatMap { context.sendResponse(reply) }
        }.map { self.terminalStatus }
    }

    func subscribeAttitudeAngularVelocityBody(request: Mavsdk_Rpc_Telemetry_SubscribeAttitudeAngularVelocityBodyRequest, context: StreamingResponseCallContext<Mavsdk_Rpc_Telemetry_AttitudeAngularVelocityBodyResponse>) -> EventLoopFuture<GRPCStatus> {
        subscribeAttitudeAngularVelocityBodyReplies.reduce(context.eventLoop.makeSucceededFuture(())) { chain, reply in
            chain.flatMap { context.sendResponse(reply) }
        }.map { self.terminalStatus }
    }

    func subscribeCameraAttitudeQuaternion(request: Mavsdk_Rpc_Telemetry_SubscribeCameraAttitudeQuaternionRequest, context: StreamingResponseCallContext<Mavsdk_Rpc_Telemetry_CameraAttitudeQuaternionResponse>) -> EventLoopFuture<GRPCStatus> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }

    func subscribeCameraAttitudeEuler(request: Mavsdk_Rpc_Telemetry_SubscribeCameraAttitudeEulerRequest, context: StreamingResponseCallContext<Mavsdk_Rpc_Telemetry_CameraAttitudeEulerResponse>) -> EventLoopFuture<GRPCStatus> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }

    func subscribeVelocityNed(request: Mavsdk_Rpc_Telemetry_SubscribeVelocityNedRequest, context: StreamingResponseCallContext<Mavsdk_Rpc_Telemetry_VelocityNedResponse>) -> EventLoopFuture<GRPCStatus> {
        subscribeVelocityNedReplies.reduce(context.eventLoop.makeSucceededFuture(())) { chain, reply in
            chain.flatMap { context.sendResponse(reply) }
        }.map { self.terminalStatus }
    }

    func subscribeGpsInfo(request: Mavsdk_Rpc_Telemetry_SubscribeGpsInfoRequest, context: StreamingResponseCallContext<Mavsdk_Rpc_Telemetry_GpsInfoResponse>) -> EventLoopFuture<GRPCStatus> {
        subscribeGpsInfoReplies.reduce(context.eventLoop.makeSucceededFuture(())) { chain, reply in
            chain.flatMap { context.sendResponse(reply) }
        }.map { self.terminalStatus }
    }

    func subscribeRawGps(request: Mavsdk_Rpc_Telemetry_SubscribeRawGpsRequest, context: StreamingResponseCallContext<Mavsdk_Rpc_Telemetry_RawGpsResponse>) -> EventLoopFuture<GRPCStatus> {
        subscribeRawGpsReplies.reduce(context.eventLoop.makeSucceededFuture(())) { chain, reply in
            chain.flatMap { context.sendResponse(reply) }
        }.map { self.terminalStatus }
    }

    func subscribeBattery(request: Mavsdk_Rpc_Telemetry_SubscribeBatteryRequest, context: StreamingResponseCallContext<Mavsdk_Rpc_Telemetry_BatteryResponse>) -> EventLoopFuture<GRPCStatus> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }

    func subscribeFlightMode(request: Mavsdk_Rpc_Telemetry_SubscribeFlightModeRequest, context: StreamingResponseCallContext<Mavsdk_Rpc_Telemetry_FlightModeResponse>) -> EventLoopFuture<GRPCStatus> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }

    func subscribeHealth(request: Mavsdk_Rpc_Telemetry_SubscribeHealthRequest, context: StreamingResponseCallContext<Mavsdk_Rpc_Telemetry_HealthResponse>) -> EventLoopFuture<GRPCStatus> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }

    func subscribeRcStatus(request: Mavsdk_Rpc_Telemetry_SubscribeRcStatusRequest, context: StreamingResponseCallContext<Mavsdk_Rpc_Telemetry_RcStatusResponse>) -> EventLoopFuture<GRPCStatus> {
        subscribeRcStatusReplies.reduce(context.eventLoop.makeSucceededFuture(())) { chain, reply in
            chain.flatMap { context.sendResponse(reply) }
        }.map { self.terminalStatus }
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
        subscribeOdometryReplies.reduce(context.eventLoop.makeSucceededFuture(())) { chain, reply in
            chain.flatMap { context.sendResponse(reply) }
        }.map { self.terminalStatus }
    }

    func subscribePositionVelocityNed(request: Mavsdk_Rpc_Telemetry_SubscribePositionVelocityNedRequest, context: StreamingResponseCallContext<Mavsdk_Rpc_Telemetry_PositionVelocityNedResponse>) -> EventLoopFuture<GRPCStatus> {
        subscribePositionVelocityNedReplies.reduce(context.eventLoop.makeSucceededFuture(())) { chain, reply in
            chain.flatMap { context.sendResponse(reply) }
        }.map { self.terminalStatus }
    }

    func subscribeGroundTruth(request: Mavsdk_Rpc_Telemetry_SubscribeGroundTruthRequest, context: StreamingResponseCallContext<Mavsdk_Rpc_Telemetry_GroundTruthResponse>) -> EventLoopFuture<GRPCStatus> {
        subscribeGroundTruthReplies.reduce(context.eventLoop.makeSucceededFuture(())) { chain, reply in
            chain.flatMap { context.sendResponse(reply) }
        }.map { self.terminalStatus }
    }

    func subscribeFixedwingMetrics(request: Mavsdk_Rpc_Telemetry_SubscribeFixedwingMetricsRequest, context: StreamingResponseCallContext<Mavsdk_Rpc_Telemetry_FixedwingMetricsResponse>) -> EventLoopFuture<GRPCStatus> {
        subscribeFixedwingMetricsReplies.reduce(context.eventLoop.makeSucceededFuture(())) { chain, reply in
            chain.flatMap { context.sendResponse(reply) }
        }.map { self.terminalStatus }
    }

    func subscribeImu(request: Mavsdk_Rpc_Telemetry_SubscribeImuRequest, context: StreamingResponseCallContext<Mavsdk_Rpc_Telemetry_ImuResponse>) -> EventLoopFuture<GRPCStatus> {
        subscribeImuReplies.reduce(context.eventLoop.makeSucceededFuture(())) { chain, reply in
            chain.flatMap { context.sendResponse(reply) }
        }.map { self.terminalStatus }
    }

    func subscribeScaledImu(request: Mavsdk_Rpc_Telemetry_SubscribeScaledImuRequest, context: StreamingResponseCallContext<Mavsdk_Rpc_Telemetry_ScaledImuResponse>) -> EventLoopFuture<GRPCStatus> {
        subscribeScaledImuReplies.reduce(context.eventLoop.makeSucceededFuture(())) { chain, reply in
            chain.flatMap { context.sendResponse(reply) }
        }.map { self.terminalStatus }
    }

    func subscribeRawImu(request: Mavsdk_Rpc_Telemetry_SubscribeRawImuRequest, context: StreamingResponseCallContext<Mavsdk_Rpc_Telemetry_RawImuResponse>) -> EventLoopFuture<GRPCStatus> {
        subscribeRawImuReplies.reduce(context.eventLoop.makeSucceededFuture(())) { chain, reply in
            chain.flatMap { context.sendResponse(reply) }
        }.map { self.terminalStatus }
    }

    func subscribeHealthAllOk(request: Mavsdk_Rpc_Telemetry_SubscribeHealthAllOkRequest, context: StreamingResponseCallContext<Mavsdk_Rpc_Telemetry_HealthAllOkResponse>) -> EventLoopFuture<GRPCStatus> {
        subscribeHealthAllOkReplies.reduce(context.eventLoop.makeSucceededFuture(())) { chain, reply in
            chain.flatMap { context.sendResponse(reply) }
        }.map { self.terminalStatus }
    }

    func subscribeUnixEpochTime(request: Mavsdk_Rpc_Telemetry_SubscribeUnixEpochTimeRequest, context: StreamingResponseCallContext<Mavsdk_Rpc_Telemetry_UnixEpochTimeResponse>) -> EventLoopFuture<GRPCStatus> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }

    func subscribeDistanceSensor(request: Mavsdk_Rpc_Telemetry_SubscribeDistanceSensorRequest, context: StreamingResponseCallContext<Mavsdk_Rpc_Telemetry_DistanceSensorResponse>) -> EventLoopFuture<GRPCStatus> {
        subscribeDistanceSensorReplies.reduce(context.eventLoop.makeSucceededFuture(())) { chain, reply in
            chain.flatMap { context.sendResponse(reply) }
        }.map { self.terminalStatus }
    }

    func subscribeScaledPressure(request: Mavsdk_Rpc_Telemetry_SubscribeScaledPressureRequest, context: StreamingResponseCallContext<Mavsdk_Rpc_Telemetry_ScaledPressureResponse>) -> EventLoopFuture<GRPCStatus> {
        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))
    }

    func subscribeHeading(request: Mavsdk_Rpc_Telemetry_SubscribeHeadingRequest, context: StreamingResponseCallContext<Mavsdk_Rpc_Telemetry_HeadingResponse>) -> EventLoopFuture<GRPCStatus> {
        subscribeHeadingReplies.reduce(context.eventLoop.makeSucceededFuture(())) { chain, reply in
            chain.flatMap { context.sendResponse(reply) }
        }.map { self.terminalStatus }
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
