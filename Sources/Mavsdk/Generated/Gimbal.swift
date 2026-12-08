import Foundation
import RxSwift
import GRPC
import NIO

/**
 Provide control over a gimbal.
 */
public class Gimbal {
    private let service: Mavsdk_Rpc_Gimbal_GimbalServiceClient
    private let scheduler: SchedulerType
    private let clientEventLoopGroup: EventLoopGroup

    /**
     Initializes a new `Gimbal` plugin.

     Normally never created manually, but used from the `Drone` helper class instead.

     - Parameters:
        - address: The address of the `MavsdkServer` instance to connect to
        - port: The port of the `MavsdkServer` instance to connect to
        - scheduler: The scheduler to be used by `Observable`s
     */
    public convenience init(address: String = "localhost",
                            port: Int32 = 50051,
                            scheduler: SchedulerType = ConcurrentDispatchQueueScheduler(qos: .background)) {
        let eventLoopGroup = MultiThreadedEventLoopGroup(numberOfThreads: 2)
        let channel = ClientConnection.insecure(group: eventLoopGroup).connect(host: address, port: Int(port))
        let service = Mavsdk_Rpc_Gimbal_GimbalServiceClient(channel: channel)

        self.init(service: service, scheduler: scheduler, eventLoopGroup: eventLoopGroup)
    }

    init(service: Mavsdk_Rpc_Gimbal_GimbalServiceClient, scheduler: SchedulerType, eventLoopGroup: EventLoopGroup) {
        self.service = service
        self.scheduler = scheduler
        self.clientEventLoopGroup = eventLoopGroup
    }

    public struct RuntimeGimbalError: Error {
        public let description: String

        init(_ description: String) {
            self.description = description
        }
    }

    
    public struct GimbalError: Error {
        public let code: Gimbal.GimbalResult.Result
        public let description: String
    }
    

    /**
     Gimbal mode type.
     */
    public enum GimbalMode: Equatable {
        ///  Yaw follow will point the gimbal to the vehicle heading.
        case yawFollow
        ///  Yaw lock will fix the gimbal poiting to an absolute direction.
        case yawLock
        case UNRECOGNIZED(Int)

        internal var rpcGimbalMode: Mavsdk_Rpc_Gimbal_GimbalMode {
            switch self {
            case .yawFollow:
                return .yawFollow
            case .yawLock:
                return .yawLock
            case .UNRECOGNIZED(let i):
                return .UNRECOGNIZED(i)
            }
        }

        internal static func translateFromRpc(_ rpcGimbalMode: Mavsdk_Rpc_Gimbal_GimbalMode) -> GimbalMode {
            switch rpcGimbalMode {
            case .yawFollow:
                return .yawFollow
            case .yawLock:
                return .yawLock
            case .UNRECOGNIZED(let i):
                return .UNRECOGNIZED(i)
            }
        }
    }

    /**
     Control mode
     */
    public enum ControlMode: Equatable {
        ///  Indicates that the component does not have control over the gimbal.
        case none
        ///  To take primary control over the gimbal.
        case primary
        ///  To take secondary control over the gimbal.
        case secondary
        case UNRECOGNIZED(Int)

        internal var rpcControlMode: Mavsdk_Rpc_Gimbal_ControlMode {
            switch self {
            case .none:
                return .none
            case .primary:
                return .primary
            case .secondary:
                return .secondary
            case .UNRECOGNIZED(let i):
                return .UNRECOGNIZED(i)
            }
        }

        internal static func translateFromRpc(_ rpcControlMode: Mavsdk_Rpc_Gimbal_ControlMode) -> ControlMode {
            switch rpcControlMode {
            case .none:
                return .none
            case .primary:
                return .primary
            case .secondary:
                return .secondary
            case .UNRECOGNIZED(let i):
                return .UNRECOGNIZED(i)
            }
        }
    }


    /**
     Control status
     */
    public struct ControlStatus: Equatable {
        public let gimbalID: Int32
        public let controlMode: ControlMode
        public let sysidPrimaryControl: Int32
        public let compidPrimaryControl: Int32
        public let sysidSecondaryControl: Int32
        public let compidSecondaryControl: Int32

        

        /**
         Initializes a new `ControlStatus`.

         
         - Parameters:
            
            - controlMode:  Control mode (none, primary or secondary)
            
            - sysidPrimaryControl:  Sysid of the component that has primary control over the gimbal (0 if no one is in control)
            
            - compidPrimaryControl:  Compid of the component that has primary control over the gimbal (0 if no one is in control)
            
            - sysidSecondaryControl:  Sysid of the component that has secondary control over the gimbal (0 if no one is in control)
            
            - compidSecondaryControl:  Compid of the component that has secondary control over the gimbal (0 if no one is in control)
            
         
         */
        public init(controlMode: ControlMode, sysidPrimaryControl: Int32, compidPrimaryControl: Int32, sysidSecondaryControl: Int32, compidSecondaryControl: Int32) {
            self.init(gimbalID: 0, controlMode: controlMode, sysidPrimaryControl: sysidPrimaryControl,
                      compidPrimaryControl: compidPrimaryControl, sysidSecondaryControl: sysidSecondaryControl,
                      compidSecondaryControl: compidSecondaryControl)
        }

        public init(gimbalID: Int32, controlMode: ControlMode, sysidPrimaryControl: Int32, compidPrimaryControl: Int32, sysidSecondaryControl: Int32, compidSecondaryControl: Int32) {
            self.gimbalID = gimbalID
            self.controlMode = controlMode
            self.sysidPrimaryControl = sysidPrimaryControl
            self.compidPrimaryControl = compidPrimaryControl
            self.sysidSecondaryControl = sysidSecondaryControl
            self.compidSecondaryControl = compidSecondaryControl
        }

        internal var rpcControlStatus: Mavsdk_Rpc_Gimbal_ControlStatus {
            var rpcControlStatus = Mavsdk_Rpc_Gimbal_ControlStatus()
            rpcControlStatus.gimbalID = gimbalID
            
                
            rpcControlStatus.controlMode = controlMode.rpcControlMode
                
            
            
                
            rpcControlStatus.sysidPrimaryControl = sysidPrimaryControl
                
            
            
                
            rpcControlStatus.compidPrimaryControl = compidPrimaryControl
                
            
            
                
            rpcControlStatus.sysidSecondaryControl = sysidSecondaryControl
                
            
            
                
            rpcControlStatus.compidSecondaryControl = compidSecondaryControl
                
            

            return rpcControlStatus
        }

        internal static func translateFromRpc(_ rpcControlStatus: Mavsdk_Rpc_Gimbal_ControlStatus) -> ControlStatus {
            return ControlStatus(gimbalID: rpcControlStatus.gimbalID, controlMode: ControlMode.translateFromRpc(rpcControlStatus.controlMode), sysidPrimaryControl: rpcControlStatus.sysidPrimaryControl, compidPrimaryControl: rpcControlStatus.compidPrimaryControl, sysidSecondaryControl: rpcControlStatus.sysidSecondaryControl, compidSecondaryControl: rpcControlStatus.compidSecondaryControl)
        }

        public static func == (lhs: ControlStatus, rhs: ControlStatus) -> Bool {
            return lhs.gimbalID == rhs.gimbalID && lhs.controlMode == rhs.controlMode
                && lhs.sysidPrimaryControl == rhs.sysidPrimaryControl
                && lhs.compidPrimaryControl == rhs.compidPrimaryControl
                && lhs.sysidSecondaryControl == rhs.sysidSecondaryControl
                && lhs.compidSecondaryControl == rhs.compidSecondaryControl
        }
    }

    /**
     Result type.
     */
    public struct GimbalResult: Equatable {
        public let result: Result
        public let resultStr: String

        
        

        /**
         Possible results returned for gimbal commands.
         */
        public enum Result: Equatable {
            ///  Unknown result.
            case unknown
            ///  Command was accepted.
            case success
            ///  Error occurred sending the command.
            case error
            ///  Command timed out.
            case timeout
            ///  Functionality not supported.
            case unsupported
            ///  No system connected.
            case noSystem
            case UNRECOGNIZED(Int)

            internal var rpcResult: Mavsdk_Rpc_Gimbal_GimbalResult.Result {
                switch self {
                case .unknown:
                    return .unknown
                case .success:
                    return .success
                case .error:
                    return .error
                case .timeout:
                    return .timeout
                case .unsupported:
                    return .unsupported
                case .noSystem:
                    return .noSystem
                case .UNRECOGNIZED(let i):
                    return .UNRECOGNIZED(i)
                }
            }

            internal static func translateFromRpc(_ rpcResult: Mavsdk_Rpc_Gimbal_GimbalResult.Result) -> Result {
                switch rpcResult {
                case .unknown:
                    return .unknown
                case .success:
                    return .success
                case .error:
                    return .error
                case .timeout:
                    return .timeout
                case .unsupported:
                    return .unsupported
                case .noSystem:
                    return .noSystem
                case .UNRECOGNIZED(let i):
                    return .UNRECOGNIZED(i)
                }
            }
        }
        

        /**
         Initializes a new `GimbalResult`.

         
         - Parameters:
            
            - result:  Result enum value
            
            - resultStr:  Human-readable English string describing the result
            
         
         */
        public init(result: Result, resultStr: String) {
            self.result = result
            self.resultStr = resultStr
        }

        internal var rpcGimbalResult: Mavsdk_Rpc_Gimbal_GimbalResult {
            var rpcGimbalResult = Mavsdk_Rpc_Gimbal_GimbalResult()
            
                
            rpcGimbalResult.result = result.rpcResult
                
            
            
                
            rpcGimbalResult.resultStr = resultStr
                
            

            return rpcGimbalResult
        }

        internal static func translateFromRpc(_ rpcGimbalResult: Mavsdk_Rpc_Gimbal_GimbalResult) -> GimbalResult {
            return GimbalResult(result: Result.translateFromRpc(rpcGimbalResult.result), resultStr: rpcGimbalResult.resultStr)
        }

        public static func == (lhs: GimbalResult, rhs: GimbalResult) -> Bool {
            return lhs.result == rhs.result
                && lhs.resultStr == rhs.resultStr
        }
    }


    /**
     Set gimbal pitch and yaw angles.

     This sets the desired pitch and yaw angles of a gimbal.
     Will return when the command is accepted, however, it might
     take the gimbal longer to actually be set to the new angles.

     - Parameters:
        - pitchDeg: Pitch angle in degrees (negative points down)
        - yawDeg: Yaw angle in degrees (positive is clock-wise, range: -180 to 180 or 0 to 360)
     
     */
    @available(*, deprecated, message: "The legacy two-angle command requires an older server; v4 gimbal commands address a specific gimbal.")
    public func setPitchAndYaw(pitchDeg: Float, yawDeg: Float) -> Completable {
        return Completable.create { completable in
            var request = Mavsdk_Rpc_Gimbal_SetPitchAndYawRequest()

            
                
            request.pitchDeg = pitchDeg
                
            
                
            request.yawDeg = yawDeg
                
            

            do {
                
                let response = self.service.setPitchAndYaw(request, callOptions: .init(timeLimit: .timeout(.seconds(15))))

                let result = try response.response.wait().gimbalResult
                if (result.result == Mavsdk_Rpc_Gimbal_GimbalResult.Result.success) {
                    completable(.completed)
                } else {
                    completable(.error(GimbalError(code: GimbalResult.Result.translateFromRpc(result.result), description: result.resultStr)))
                }
                
            } catch {
                completable(.error(LegacyRPCUnavailable.map(error, api: "Gimbal.setPitchAndYaw",
                    migration: "The legacy two-angle command requires an older server; v4 gimbal commands address a specific gimbal.")))
            }

            return Disposables.create()
        }
    }

    /**
     Set gimbal angular rates around pitch and yaw axes.

     This sets the desired angular rates around pitch and yaw axes of a gimbal.
     Will return when the command is accepted, however, it might
     take the gimbal longer to actually reach the angular rate.

     - Parameters:
        - pitchRateDegS: Angular rate around pitch axis in degrees/second (negative downward)
        - yawRateDegS: Angular rate around yaw axis in degrees/second (positive is clock-wise)
     
     */
    @available(*, deprecated, message: "The legacy two-axis rate command requires an older server; v4 gimbal commands address a specific gimbal.")
    public func setPitchRateAndYawRate(pitchRateDegS: Float, yawRateDegS: Float) -> Completable {
        return Completable.create { completable in
            var request = Mavsdk_Rpc_Gimbal_SetPitchRateAndYawRateRequest()

            
                
            request.pitchRateDegS = pitchRateDegS
                
            
                
            request.yawRateDegS = yawRateDegS
                
            

            do {
                
                let response = self.service.setPitchRateAndYawRate(request, callOptions: .init(timeLimit: .timeout(.seconds(15))))

                let result = try response.response.wait().gimbalResult
                if (result.result == Mavsdk_Rpc_Gimbal_GimbalResult.Result.success) {
                    completable(.completed)
                } else {
                    completable(.error(GimbalError(code: GimbalResult.Result.translateFromRpc(result.result), description: result.resultStr)))
                }
                
            } catch {
                completable(.error(LegacyRPCUnavailable.map(error, api: "Gimbal.setPitchRateAndYawRate",
                    migration: "The legacy two-axis rate command requires an older server; v4 gimbal commands address a specific gimbal.")))
            }

            return Disposables.create()
        }
    }

    /**
     Set gimbal mode.

     This sets the desired yaw mode of a gimbal.
     Will return when the command is accepted. However, it might
     take the gimbal longer to actually be set to the new angles.

     - Parameter gimbalMode: The mode to be set.
     
     */
    @available(*, deprecated, message: "The separate legacy mode command requires an older server; v4 gimbal commands carry mode per request.")
    public func setMode(gimbalMode: GimbalMode) -> Completable {
        return Completable.create { completable in
            var request = Mavsdk_Rpc_Gimbal_SetModeRequest()

            
                
            request.gimbalMode = gimbalMode.rpcGimbalMode
                
            

            do {
                
                let response = self.service.setMode(request, callOptions: .init(timeLimit: .timeout(.seconds(15))))

                let result = try response.response.wait().gimbalResult
                if (result.result == Mavsdk_Rpc_Gimbal_GimbalResult.Result.success) {
                    completable(.completed)
                } else {
                    completable(.error(GimbalError(code: GimbalResult.Result.translateFromRpc(result.result), description: result.resultStr)))
                }
                
            } catch {
                completable(.error(LegacyRPCUnavailable.map(error, api: "Gimbal.setMode",
                    migration: "The separate legacy mode command requires an older server; v4 gimbal commands carry mode per request.")))
            }

            return Disposables.create()
        }
    }

    /**
     Set gimbal region of interest (ROI).

     This sets a region of interest that the gimbal will point to.
     The gimbal will continue to point to the specified region until it
     receives a new command.
     The function will return when the command is accepted, however, it might
     take the gimbal longer to actually rotate to the ROI.

     - Parameters:
        - latitudeDeg: Latitude in degrees
        - longitudeDeg: Longitude in degrees
        - altitudeM: Altitude in metres (AMSL)
     
     */
    @available(*, deprecated, message: "The legacy region-of-interest packet is incompatible with the packaged v4 server.")
    public func setRoiLocation(latitudeDeg: Double, longitudeDeg: Double, altitudeM: Float) -> Completable {
        .error(IncompatibleV4WireAPI(api: "Gimbal.setRoiLocation"))
    }

    /**
     Take control.

     There can be only two components in control of a gimbal at any given time.
     One with "primary" control, and one with "secondary" control. The way the
     secondary control is implemented is not specified and hence depends on the
     vehicle.

     Components are expected to be cooperative, which means that they can
     override each other and should therefore do it carefully.

     - Parameter controlMode: Control mode (primary or secondary)
     
     */
    @available(*, deprecated, message: "MAVSDK v4 requires an explicit gimbal ID.")
    public func takeControl(controlMode: ControlMode) -> Completable {
        .error(RuntimeGimbalError("Specify the gimbal ID; this API will not issue an all-gimbal command."))
    }

    public func takeControl(gimbalID: Int32, controlMode: ControlMode) -> Completable {
        guard gimbalID > 0 else { return .error(RuntimeGimbalError("A positive gimbal ID is required.")) }
        guard controlMode == .primary || controlMode == .secondary else {
            return .error(RuntimeGimbalError("Specify primary or secondary control."))
        }
        return Completable.create { complete in
            let request = Mavsdk_Rpc_Gimbal_TakeControlRequest.with {
                $0.gimbalID = gimbalID
                $0.controlMode = controlMode.rpcControlMode
            }
            let call = self.service.takeControl(request, callOptions: .init(timeLimit: .timeout(.seconds(15))))
            call.response.whenComplete { result in
                switch result {
                case .failure(let error): complete(.error(error))
                case .success(let reply):
                    guard reply.hasGimbalResult else {
                        complete(.error(RuntimeGimbalError("Missing gimbal result.")))
                        return
                    }
                    let result = GimbalResult.translateFromRpc(reply.gimbalResult)
                    if result.result == .success { complete(.completed) }
                    else { complete(.error(GimbalError(code: result.result, description: result.resultStr))) }
                }
            }
            return Disposables.create { call.cancel(promise: nil) }
        }
    }

    /**
     Release control.

     Release control, such that other components can control the gimbal.

     
     */
    @available(*, deprecated, message: "MAVSDK v4 requires an explicit gimbal ID.")
    public func releaseControl() -> Completable {
        .error(RuntimeGimbalError("Specify the gimbal ID; this API will not issue an all-gimbal command."))
    }

    public func releaseControl(gimbalID: Int32) -> Completable {
        guard gimbalID > 0 else { return .error(RuntimeGimbalError("A positive gimbal ID is required.")) }
        return Completable.create { complete in
            let request = Mavsdk_Rpc_Gimbal_ReleaseControlRequest.with {
                $0.gimbalID = gimbalID
            }
            let call = self.service.releaseControl(request, callOptions: .init(timeLimit: .timeout(.seconds(15))))
            call.response.whenComplete { result in
                switch result {
                case .failure(let error): complete(.error(error))
                case .success(let reply):
                    guard reply.hasGimbalResult else {
                        complete(.error(RuntimeGimbalError("Missing gimbal result.")))
                        return
                    }
                    let result = GimbalResult.translateFromRpc(reply.gimbalResult)
                    if result.result == .success { complete(.completed) }
                    else { complete(.error(GimbalError(code: result.result, description: result.resultStr))) }
                }
            }
            return Disposables.create { call.cancel(promise: nil) }
        }
    }


    /**
     Subscribe to control status updates.

     This allows a component to know if it has primary, secondary or
     no control over the gimbal. Also, it gives the system and component ids
     of the other components in control (if any).
     */
    public lazy var control: Observable<ControlStatus> = createControlObservable()



    private func createControlObservable() -> Observable<ControlStatus> {
        Observable.create { [service] observer in
            let call = service.subscribeControl(.init()) { reply in
                guard reply.hasControlStatus else {
                    observer.onError(RuntimeGimbalError("Missing gimbal control status."))
                    return
                }
                observer.onNext(ControlStatus.translateFromRpc(reply.controlStatus))
            }
            call.status.whenComplete { result in
                switch result {
                case .failure(let error): observer.onError(error)
                case .success(let status):
                    if status.code == .ok { observer.onCompleted() }
                    else { observer.onError(status) }
                }
            }
            return Disposables.create { call.cancel(promise: nil) }
        }
        .share(replay: 1, scope: .whileConnected)
    }
}