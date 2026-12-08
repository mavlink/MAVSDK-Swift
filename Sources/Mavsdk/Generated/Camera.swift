import Foundation
import RxSwift
import GRPC
import NIO

/**
 Can be used to manage cameras that implement the MAVLink
 Camera Protocol: https://mavlink.io/en/protocol/camera.html.

 Component-aware overloads accept a MAVLink camera component ID.
 The legacy command overloads default to the standard primary camera (100) and honor a locally selected camera index.
 Other legacy camera operations must be checked individually for v4 compatibility.
 */
public class Camera {
    private let service: Mavsdk_Rpc_Camera_CameraServiceClient
    private let scheduler: SchedulerType
    private let clientEventLoopGroup: EventLoopGroup
    private static let primaryCameraComponentID: Int32 = 100
    private let cameraSelectionLock = NSLock()
    private var cameraSelection: Int32?

    private var selectedCameraComponentID: Int32? {
        cameraSelectionLock.lock()
        defer { cameraSelectionLock.unlock() }
        return cameraSelection
    }

    private var commandCameraComponentID: Int32 {
        selectedCameraComponentID ?? Self.primaryCameraComponentID
    }

    private static func invalidComponentID(_ id: Int32) -> CameraError? {
        guard (1...255).contains(id) else {
            return CameraError(code: .wrongArgument, description: "Camera component ID must be in 1...255.")
        }
        return nil
    }

    private func checkedUnary<Request, Reply, Value>(
        _ start: @escaping (CallOptions) -> UnaryCall<Request, Reply>,
        result: @escaping (Reply) -> Mavsdk_Rpc_Camera_CameraResult?,
        decode: @escaping (Reply) throws -> Value
    ) -> Single<Value> {
        Single.create { receiver in
            let call = start(CallOptions(timeLimit: .timeout(.seconds(15))))
            call.response.whenComplete { response in
                receiver(response.flatMap { reply in
                    guard let raw = result(reply) else {
                        return .failure(RuntimeCameraError("Missing camera result"))
                    }
                    let translated = CameraResult.translateFromRpc(raw)
                    guard translated.result == .success else {
                        return .failure(CameraError(code: translated.result, description: translated.resultStr))
                    }
                    return Result { try decode(reply) }
                })
            }
            return Disposables.create { call.cancel(promise: nil) }
        }
    }

    /**
     Initializes a new `Camera` plugin.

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
        let service = Mavsdk_Rpc_Camera_CameraServiceClient(channel: channel)

        self.init(service: service, scheduler: scheduler, eventLoopGroup: eventLoopGroup)
    }

    init(service: Mavsdk_Rpc_Camera_CameraServiceClient, scheduler: SchedulerType, eventLoopGroup: EventLoopGroup) {
        self.service = service
        self.scheduler = scheduler
        self.clientEventLoopGroup = eventLoopGroup
    }

    public struct RuntimeCameraError: Error {
        public let description: String

        init(_ description: String) {
            self.description = description
        }
    }

    
    public struct CameraError: Error {
        public let code: Camera.CameraResult.Result
        public let description: String
    }
    

    /**
     Camera mode type.
     */
    public enum Mode: Equatable {
        ///  Unknown.
        case unknown
        ///  Photo mode.
        case photo
        ///  Video mode.
        case video
        case UNRECOGNIZED(Int)

        internal var rpcMode: Mavsdk_Rpc_Camera_Mode {
            switch self {
            case .unknown:
                return .unknown
            case .photo:
                return .photo
            case .video:
                return .video
            case .UNRECOGNIZED(let i):
                return .UNRECOGNIZED(i)
            }
        }

        internal static func translateFromRpc(_ rpcMode: Mavsdk_Rpc_Camera_Mode) -> Mode {
            switch rpcMode {
            case .unknown:
                return .unknown
            case .photo:
                return .photo
            case .video:
                return .video
            case .UNRECOGNIZED(let i):
                return .UNRECOGNIZED(i)
            }
        }
    }

    /**
     Photos range type.
     */
    public enum PhotosRange: Equatable {
        ///  All the photos present on the camera.
        case all
        ///  Photos taken since MAVSDK got connected.
        case sinceConnection
        case UNRECOGNIZED(Int)

        internal var rpcPhotosRange: Mavsdk_Rpc_Camera_PhotosRange {
            switch self {
            case .all:
                return .all
            case .sinceConnection:
                return .sinceConnection
            case .UNRECOGNIZED(let i):
                return .UNRECOGNIZED(i)
            }
        }

        internal static func translateFromRpc(_ rpcPhotosRange: Mavsdk_Rpc_Camera_PhotosRange) -> PhotosRange {
            switch rpcPhotosRange {
            case .all:
                return .all
            case .sinceConnection:
                return .sinceConnection
            case .UNRECOGNIZED(let i):
                return .UNRECOGNIZED(i)
            }
        }
    }


    /**
     Result type.
     */
    public struct CameraResult: Equatable {
        public let result: Result
        public let resultStr: String

        
        

        /**
         Possible results returned for camera commands
         */
        public enum Result: Equatable {
            ///  Unknown result.
            case unknown
            ///  Command executed successfully.
            case success
            ///  Command in progress.
            case inProgress
            ///  Camera is busy and rejected command.
            case busy
            ///  Camera denied the command.
            case denied
            ///  An error has occurred while executing the command.
            case error
            ///  Command timed out.
            case timeout
            ///  Command has wrong argument(s).
            case wrongArgument
            ///  No system connected.
            case noSystem
            case UNRECOGNIZED(Int)

            internal var rpcResult: Mavsdk_Rpc_Camera_CameraResult.Result {
                switch self {
                case .unknown:
                    return .unknown
                case .success:
                    return .success
                case .inProgress:
                    return .inProgress
                case .busy:
                    return .busy
                case .denied:
                    return .denied
                case .error:
                    return .error
                case .timeout:
                    return .timeout
                case .wrongArgument:
                    return .wrongArgument
                case .noSystem:
                    return .noSystem
                case .UNRECOGNIZED(let i):
                    return .UNRECOGNIZED(i)
                }
            }

            internal static func translateFromRpc(_ rpcResult: Mavsdk_Rpc_Camera_CameraResult.Result) -> Result {
                switch rpcResult {
                case .unknown:
                    return .unknown
                case .success:
                    return .success
                case .inProgress:
                    return .inProgress
                case .busy:
                    return .busy
                case .denied:
                    return .denied
                case .error:
                    return .error
                case .timeout:
                    return .timeout
                case .wrongArgument:
                    return .wrongArgument
                case .noSystem:
                    return .noSystem
                case .UNRECOGNIZED(let i):
                    return .UNRECOGNIZED(i)
                }
            }
        }
        

        /**
         Initializes a new `CameraResult`.

         
         - Parameters:
            
            - result:  Result enum value
            
            - resultStr:  Human-readable English string describing the result
            
         
         */
        public init(result: Result, resultStr: String) {
            self.result = result
            self.resultStr = resultStr
        }

        internal var rpcCameraResult: Mavsdk_Rpc_Camera_CameraResult {
            var rpcCameraResult = Mavsdk_Rpc_Camera_CameraResult()
            
                
            rpcCameraResult.result = result.rpcResult
                
            
            
                
            rpcCameraResult.resultStr = resultStr
                
            

            return rpcCameraResult
        }

        internal static func translateFromRpc(_ rpcCameraResult: Mavsdk_Rpc_Camera_CameraResult) -> CameraResult {
            return CameraResult(result: Result.translateFromRpc(rpcCameraResult.result), resultStr: rpcCameraResult.resultStr)
        }

        public static func == (lhs: CameraResult, rhs: CameraResult) -> Bool {
            return lhs.result == rhs.result
                && lhs.resultStr == rhs.resultStr
        }
    }

    /**
     Position type in global coordinates.
     */
    public struct Position: Equatable {
        public let latitudeDeg: Double
        public let longitudeDeg: Double
        public let absoluteAltitudeM: Float
        public let relativeAltitudeM: Float

        

        /**
         Initializes a new `Position`.

         
         - Parameters:
            
            - latitudeDeg:  Latitude in degrees (range: -90 to +90)
            
            - longitudeDeg:  Longitude in degrees (range: -180 to +180)
            
            - absoluteAltitudeM:  Altitude AMSL (above mean sea level) in metres
            
            - relativeAltitudeM:  Altitude relative to takeoff altitude in metres
            
         
         */
        public init(latitudeDeg: Double, longitudeDeg: Double, absoluteAltitudeM: Float, relativeAltitudeM: Float) {
            self.latitudeDeg = latitudeDeg
            self.longitudeDeg = longitudeDeg
            self.absoluteAltitudeM = absoluteAltitudeM
            self.relativeAltitudeM = relativeAltitudeM
        }

        internal var rpcPosition: Mavsdk_Rpc_Camera_Position {
            var rpcPosition = Mavsdk_Rpc_Camera_Position()
            
                
            rpcPosition.latitudeDeg = latitudeDeg
                
            
            
                
            rpcPosition.longitudeDeg = longitudeDeg
                
            
            
                
            rpcPosition.absoluteAltitudeM = absoluteAltitudeM
                
            
            
                
            rpcPosition.relativeAltitudeM = relativeAltitudeM
                
            

            return rpcPosition
        }

        internal static func translateFromRpc(_ rpcPosition: Mavsdk_Rpc_Camera_Position) -> Position {
            return Position(latitudeDeg: rpcPosition.latitudeDeg, longitudeDeg: rpcPosition.longitudeDeg, absoluteAltitudeM: rpcPosition.absoluteAltitudeM, relativeAltitudeM: rpcPosition.relativeAltitudeM)
        }

        public static func == (lhs: Position, rhs: Position) -> Bool {
            return lhs.latitudeDeg == rhs.latitudeDeg
                && lhs.longitudeDeg == rhs.longitudeDeg
                && lhs.absoluteAltitudeM == rhs.absoluteAltitudeM
                && lhs.relativeAltitudeM == rhs.relativeAltitudeM
        }
    }

    /**
     Quaternion type.

     All rotations and axis systems follow the right-hand rule.
     The Hamilton quaternion product definition is used.
     A zero-rotation quaternion is represented by (1,0,0,0).
     The quaternion could also be written as w + xi + yj + zk.

     For more info see: https://en.wikipedia.org/wiki/Quaternion
     */
    public struct Quaternion: Equatable {
        public let w: Float
        public let x: Float
        public let y: Float
        public let z: Float

        

        /**
         Initializes a new `Quaternion`.

         
         - Parameters:
            
            - w:  Quaternion entry 0, also denoted as a
            
            - x:  Quaternion entry 1, also denoted as b
            
            - y:  Quaternion entry 2, also denoted as c
            
            - z:  Quaternion entry 3, also denoted as d
            
         
         */
        public init(w: Float, x: Float, y: Float, z: Float) {
            self.w = w
            self.x = x
            self.y = y
            self.z = z
        }

        internal var rpcQuaternion: Mavsdk_Rpc_Camera_Quaternion {
            var rpcQuaternion = Mavsdk_Rpc_Camera_Quaternion()
            
                
            rpcQuaternion.w = w
                
            
            
                
            rpcQuaternion.x = x
                
            
            
                
            rpcQuaternion.y = y
                
            
            
                
            rpcQuaternion.z = z
                
            

            return rpcQuaternion
        }

        internal static func translateFromRpc(_ rpcQuaternion: Mavsdk_Rpc_Camera_Quaternion) -> Quaternion {
            return Quaternion(w: rpcQuaternion.w, x: rpcQuaternion.x, y: rpcQuaternion.y, z: rpcQuaternion.z)
        }

        public static func == (lhs: Quaternion, rhs: Quaternion) -> Bool {
            return lhs.w == rhs.w
                && lhs.x == rhs.x
                && lhs.y == rhs.y
                && lhs.z == rhs.z
        }
    }

    /**
     Euler angle type.

     All rotations and axis systems follow the right-hand rule.
     The Euler angles follow the convention of a 3-2-1 intrinsic Tait-Bryan rotation sequence.

     For more info see https://en.wikipedia.org/wiki/Euler_angles
     */
    public struct EulerAngle: Equatable {
        public let rollDeg: Float
        public let pitchDeg: Float
        public let yawDeg: Float

        

        /**
         Initializes a new `EulerAngle`.

         
         - Parameters:
            
            - rollDeg:  Roll angle in degrees, positive is banking to the right
            
            - pitchDeg:  Pitch angle in degrees, positive is pitching nose up
            
            - yawDeg:  Yaw angle in degrees, positive is clock-wise seen from above
            
         
         */
        public init(rollDeg: Float, pitchDeg: Float, yawDeg: Float) {
            self.rollDeg = rollDeg
            self.pitchDeg = pitchDeg
            self.yawDeg = yawDeg
        }

        internal var rpcEulerAngle: Mavsdk_Rpc_Camera_EulerAngle {
            var rpcEulerAngle = Mavsdk_Rpc_Camera_EulerAngle()
            
                
            rpcEulerAngle.rollDeg = rollDeg
                
            
            
                
            rpcEulerAngle.pitchDeg = pitchDeg
                
            
            
                
            rpcEulerAngle.yawDeg = yawDeg
                
            

            return rpcEulerAngle
        }

        internal static func translateFromRpc(_ rpcEulerAngle: Mavsdk_Rpc_Camera_EulerAngle) -> EulerAngle {
            return EulerAngle(rollDeg: rpcEulerAngle.rollDeg, pitchDeg: rpcEulerAngle.pitchDeg, yawDeg: rpcEulerAngle.yawDeg)
        }

        public static func == (lhs: EulerAngle, rhs: EulerAngle) -> Bool {
            return lhs.rollDeg == rhs.rollDeg
                && lhs.pitchDeg == rhs.pitchDeg
                && lhs.yawDeg == rhs.yawDeg
        }
    }

    /**
     Information about a picture just captured.
     */
    public struct CaptureInfo: Equatable {
        public let componentID: Int32
        public let position: Position
        public let attitudeQuaternion: Quaternion
        public let attitudeEulerAngle: EulerAngle
        public let timeUtcUs: UInt64
        public let isSuccess: Bool
        public let index: Int32
        public let fileURL: String

        

        /**
         Initializes a new `CaptureInfo`.

         
         - Parameters:
            
            - position:  Location where the picture was taken
            
            - attitudeQuaternion:  Attitude of the camera when the picture was taken (quaternion)
            
            - attitudeEulerAngle:  Attitude of the camera when the picture was taken (euler angle)
            
            - timeUtcUs:  Timestamp in UTC (since UNIX epoch) in microseconds
            
            - isSuccess:  True if the capture was successful
            
            - index:  Zero-based index of this image since vehicle was armed
            
            - fileURL:  Download URL of this image
            
         
         */
        public init(position: Position, attitudeQuaternion: Quaternion, attitudeEulerAngle: EulerAngle, timeUtcUs: UInt64, isSuccess: Bool, index: Int32, fileURL: String) {
            self.init(componentID: 0, position: position, attitudeQuaternion: attitudeQuaternion,
                      attitudeEulerAngle: attitudeEulerAngle, timeUtcUs: timeUtcUs,
                      isSuccess: isSuccess, index: index, fileURL: fileURL)
        }

        public init(componentID: Int32, position: Position, attitudeQuaternion: Quaternion, attitudeEulerAngle: EulerAngle, timeUtcUs: UInt64, isSuccess: Bool, index: Int32, fileURL: String) {
            self.componentID = componentID
            self.position = position
            self.attitudeQuaternion = attitudeQuaternion
            self.attitudeEulerAngle = attitudeEulerAngle
            self.timeUtcUs = timeUtcUs
            self.isSuccess = isSuccess
            self.index = index
            self.fileURL = fileURL
        }

        internal var rpcCaptureInfo: Mavsdk_Rpc_Camera_CaptureInfo {
            var rpcCaptureInfo = Mavsdk_Rpc_Camera_CaptureInfo()
            
                
            rpcCaptureInfo.componentID = componentID
            rpcCaptureInfo.position = position.rpcPosition
                
            
            
                
            rpcCaptureInfo.attitudeQuaternion = attitudeQuaternion.rpcQuaternion
                
            
            
                
            rpcCaptureInfo.attitudeEulerAngle = attitudeEulerAngle.rpcEulerAngle
                
            
            
                
            rpcCaptureInfo.timeUtcUs = timeUtcUs
                
            
            
                
            rpcCaptureInfo.isSuccess = isSuccess
                
            
            
                
            rpcCaptureInfo.index = index
                
            
            
                
            rpcCaptureInfo.fileURL = fileURL
                
            

            return rpcCaptureInfo
        }

        internal static func translateFromRpc(_ rpcCaptureInfo: Mavsdk_Rpc_Camera_CaptureInfo) -> CaptureInfo {
            return CaptureInfo(componentID: rpcCaptureInfo.componentID, position: Position.translateFromRpc(rpcCaptureInfo.position), attitudeQuaternion: Quaternion.translateFromRpc(rpcCaptureInfo.attitudeQuaternion), attitudeEulerAngle: EulerAngle.translateFromRpc(rpcCaptureInfo.attitudeEulerAngle), timeUtcUs: rpcCaptureInfo.timeUtcUs, isSuccess: rpcCaptureInfo.isSuccess, index: rpcCaptureInfo.index, fileURL: rpcCaptureInfo.fileURL)
        }

        public static func == (lhs: CaptureInfo, rhs: CaptureInfo) -> Bool {
            return lhs.componentID == rhs.componentID
                && lhs.position == rhs.position
                && lhs.attitudeQuaternion == rhs.attitudeQuaternion
                && lhs.attitudeEulerAngle == rhs.attitudeEulerAngle
                && lhs.timeUtcUs == rhs.timeUtcUs
                && lhs.isSuccess == rhs.isSuccess
                && lhs.index == rhs.index
                && lhs.fileURL == rhs.fileURL
        }
    }

    /**
     Type for video stream settings.
     */
    public struct VideoStreamSettings: Equatable {
        public let frameRateHz: Float
        public let horizontalResolutionPix: UInt32
        public let verticalResolutionPix: UInt32
        public let bitRateBS: UInt32
        public let rotationDeg: UInt32
        public let uri: String
        public let horizontalFovDeg: Float

        

        /**
         Initializes a new `VideoStreamSettings`.

         
         - Parameters:
            
            - frameRateHz:  Frames per second
            
            - horizontalResolutionPix:  Horizontal resolution (in pixels)
            
            - verticalResolutionPix:  Vertical resolution (in pixels)
            
            - bitRateBS:  Bit rate (in bits per second)
            
            - rotationDeg:  Video image rotation (clockwise, 0-359 degrees)
            
            - uri:  Video stream URI
            
            - horizontalFovDeg:  Horizontal fov in degrees
            
         
         */
        public init(frameRateHz: Float, horizontalResolutionPix: UInt32, verticalResolutionPix: UInt32, bitRateBS: UInt32, rotationDeg: UInt32, uri: String, horizontalFovDeg: Float) {
            self.frameRateHz = frameRateHz
            self.horizontalResolutionPix = horizontalResolutionPix
            self.verticalResolutionPix = verticalResolutionPix
            self.bitRateBS = bitRateBS
            self.rotationDeg = rotationDeg
            self.uri = uri
            self.horizontalFovDeg = horizontalFovDeg
        }

        internal var rpcVideoStreamSettings: Mavsdk_Rpc_Camera_VideoStreamSettings {
            var rpcVideoStreamSettings = Mavsdk_Rpc_Camera_VideoStreamSettings()
            
                
            rpcVideoStreamSettings.frameRateHz = frameRateHz
                
            
            
                
            rpcVideoStreamSettings.horizontalResolutionPix = horizontalResolutionPix
                
            
            
                
            rpcVideoStreamSettings.verticalResolutionPix = verticalResolutionPix
                
            
            
                
            rpcVideoStreamSettings.bitRateBS = bitRateBS
                
            
            
                
            rpcVideoStreamSettings.rotationDeg = rotationDeg
                
            
            
                
            rpcVideoStreamSettings.uri = uri
                
            
            
                
            rpcVideoStreamSettings.horizontalFovDeg = horizontalFovDeg
                
            

            return rpcVideoStreamSettings
        }

        internal static func translateFromRpc(_ rpcVideoStreamSettings: Mavsdk_Rpc_Camera_VideoStreamSettings) -> VideoStreamSettings {
            return VideoStreamSettings(frameRateHz: rpcVideoStreamSettings.frameRateHz, horizontalResolutionPix: rpcVideoStreamSettings.horizontalResolutionPix, verticalResolutionPix: rpcVideoStreamSettings.verticalResolutionPix, bitRateBS: rpcVideoStreamSettings.bitRateBS, rotationDeg: rpcVideoStreamSettings.rotationDeg, uri: rpcVideoStreamSettings.uri, horizontalFovDeg: rpcVideoStreamSettings.horizontalFovDeg)
        }

        public static func == (lhs: VideoStreamSettings, rhs: VideoStreamSettings) -> Bool {
            return lhs.frameRateHz == rhs.frameRateHz
                && lhs.horizontalResolutionPix == rhs.horizontalResolutionPix
                && lhs.verticalResolutionPix == rhs.verticalResolutionPix
                && lhs.bitRateBS == rhs.bitRateBS
                && lhs.rotationDeg == rhs.rotationDeg
                && lhs.uri == rhs.uri
                && lhs.horizontalFovDeg == rhs.horizontalFovDeg
        }
    }

    /**
     Information about the video stream.
     */
    public struct VideoStreamInfo: Equatable {
        public let streamID: Int32
        public let settings: VideoStreamSettings
        public let status: VideoStreamStatus
        public let spectrum: VideoStreamSpectrum

        
        

        /**
         Video stream status type.
         */
        public enum VideoStreamStatus: Equatable {
            ///  Video stream is not running.
            case notRunning
            ///  Video stream is running.
            case inProgress
            case UNRECOGNIZED(Int)

            internal var rpcVideoStreamStatus: Mavsdk_Rpc_Camera_VideoStreamInfo.VideoStreamStatus {
                switch self {
                case .notRunning:
                    return .notRunning
                case .inProgress:
                    return .inProgress
                case .UNRECOGNIZED(let i):
                    return .UNRECOGNIZED(i)
                }
            }

            internal static func translateFromRpc(_ rpcVideoStreamStatus: Mavsdk_Rpc_Camera_VideoStreamInfo.VideoStreamStatus) -> VideoStreamStatus {
                switch rpcVideoStreamStatus {
                case .notRunning:
                    return .notRunning
                case .inProgress:
                    return .inProgress
                case .UNRECOGNIZED(let i):
                    return .UNRECOGNIZED(i)
                }
            }
        }
        
        

        /**
         Video stream light spectrum type
         */
        public enum VideoStreamSpectrum: Equatable {
            ///  Unknown.
            case unknown
            ///  Visible light.
            case visibleLight
            ///  Infrared.
            case infrared
            case UNRECOGNIZED(Int)

            internal var rpcVideoStreamSpectrum: Mavsdk_Rpc_Camera_VideoStreamInfo.VideoStreamSpectrum {
                switch self {
                case .unknown:
                    return .unknown
                case .visibleLight:
                    return .visibleLight
                case .infrared:
                    return .infrared
                case .UNRECOGNIZED(let i):
                    return .UNRECOGNIZED(i)
                }
            }

            internal static func translateFromRpc(_ rpcVideoStreamSpectrum: Mavsdk_Rpc_Camera_VideoStreamInfo.VideoStreamSpectrum) -> VideoStreamSpectrum {
                switch rpcVideoStreamSpectrum {
                case .unknown:
                    return .unknown
                case .visibleLight:
                    return .visibleLight
                case .infrared:
                    return .infrared
                case .UNRECOGNIZED(let i):
                    return .UNRECOGNIZED(i)
                }
            }
        }
        

        /**
         Initializes a new `VideoStreamInfo`.

         
         - Parameters:
            
            - settings:  Video stream settings
            
            - status:  Current status of video streaming
            
            - spectrum:  Light-spectrum of the video stream
            
         
         */
        public init(settings: VideoStreamSettings, status: VideoStreamStatus, spectrum: VideoStreamSpectrum) {
            self.init(streamID: 0, settings: settings, status: status, spectrum: spectrum)
        }

        public init(streamID: Int32, settings: VideoStreamSettings, status: VideoStreamStatus, spectrum: VideoStreamSpectrum) {
            self.streamID = streamID
            self.settings = settings
            self.status = status
            self.spectrum = spectrum
        }

        internal var rpcVideoStreamInfo: Mavsdk_Rpc_Camera_VideoStreamInfo {
            var rpcVideoStreamInfo = Mavsdk_Rpc_Camera_VideoStreamInfo()
            
                
            rpcVideoStreamInfo.streamID = streamID
            rpcVideoStreamInfo.settings = settings.rpcVideoStreamSettings
                
            
            
                
            rpcVideoStreamInfo.status = status.rpcVideoStreamStatus
                
            
            
                
            rpcVideoStreamInfo.spectrum = spectrum.rpcVideoStreamSpectrum
                
            

            return rpcVideoStreamInfo
        }

        internal static func translateFromRpc(_ rpcVideoStreamInfo: Mavsdk_Rpc_Camera_VideoStreamInfo) -> VideoStreamInfo {
            return VideoStreamInfo(streamID: rpcVideoStreamInfo.streamID, settings: VideoStreamSettings.translateFromRpc(rpcVideoStreamInfo.settings), status: VideoStreamStatus.translateFromRpc(rpcVideoStreamInfo.status), spectrum: VideoStreamSpectrum.translateFromRpc(rpcVideoStreamInfo.spectrum))
        }

        public static func == (lhs: VideoStreamInfo, rhs: VideoStreamInfo) -> Bool {
            return lhs.streamID == rhs.streamID
                && lhs.settings == rhs.settings
                && lhs.status == rhs.status
                && lhs.spectrum == rhs.spectrum
        }
    }

    /**
     Information about the camera status.
     */
    public struct Status: Equatable {
        public let componentID: Int32
        public let videoOn: Bool
        public let photoIntervalOn: Bool
        public let usedStorageMib: Float
        public let availableStorageMib: Float
        public let totalStorageMib: Float
        public let recordingTimeS: Float
        public let mediaFolderName: String
        public let storageStatus: StorageStatus
        public let storageID: UInt32
        public let storageType: StorageType

        
        

        /**
         Storage status type.
         */
        public enum StorageStatus: Equatable {
            ///  Status not available.
            case notAvailable
            ///  Storage is not formatted (i.e. has no recognized file system).
            case unformatted
            ///  Storage is formatted (i.e. has recognized a file system).
            case formatted
            ///  Storage status is not supported.
            case notSupported
            case UNRECOGNIZED(Int)

            internal var rpcStorageStatus: Mavsdk_Rpc_Camera_Storage.StorageStatus {
                switch self {
                case .notAvailable:
                    return .notAvailable
                case .unformatted:
                    return .unformatted
                case .formatted:
                    return .formatted
                case .notSupported:
                    return .notSupported
                case .UNRECOGNIZED(let i):
                    return .UNRECOGNIZED(i)
                }
            }

            internal static func translateFromRpc(_ rpcStorageStatus: Mavsdk_Rpc_Camera_Storage.StorageStatus) -> StorageStatus {
                switch rpcStorageStatus {
                case .notAvailable:
                    return .notAvailable
                case .unformatted:
                    return .unformatted
                case .formatted:
                    return .formatted
                case .notSupported:
                    return .notSupported
                case .UNRECOGNIZED(let i):
                    return .UNRECOGNIZED(i)
                }
            }
        }
        
        

        /**
         Storage type.
         */
        public enum StorageType: Equatable {
            ///  Storage type unknown.
            case unknown
            ///  Storage type USB stick.
            case usbStick
            ///  Storage type SD card.
            case sd
            ///  Storage type MicroSD card.
            case microsd
            ///  Storage type HD mass storage.
            case hd
            ///  Storage type other, not listed.
            case other
            case UNRECOGNIZED(Int)

            internal var rpcStorageType: Mavsdk_Rpc_Camera_Storage.StorageType {
                switch self {
                case .unknown:
                    return .unknown
                case .usbStick:
                    return .usbStick
                case .sd:
                    return .sd
                case .microsd:
                    return .microsd
                case .hd:
                    return .hd
                case .other:
                    return .other
                case .UNRECOGNIZED(let i):
                    return .UNRECOGNIZED(i)
                }
            }

            internal static func translateFromRpc(_ rpcStorageType: Mavsdk_Rpc_Camera_Storage.StorageType) -> StorageType {
                switch rpcStorageType {
                case .unknown:
                    return .unknown
                case .usbStick:
                    return .usbStick
                case .sd:
                    return .sd
                case .microsd:
                    return .microsd
                case .hd:
                    return .hd
                case .other:
                    return .other
                case .UNRECOGNIZED(let i):
                    return .UNRECOGNIZED(i)
                }
            }
        }
        

        /**
         Initializes a new `Status`.

         
         - Parameters:
            
            - videoOn:  Whether video recording is currently in process
            
            - photoIntervalOn:  Whether a photo interval is currently in process
            
            - usedStorageMib:  Used storage (in MiB)
            
            - availableStorageMib:  Available storage (in MiB)
            
            - totalStorageMib:  Total storage (in MiB)
            
            - recordingTimeS:  Elapsed time since starting the video recording (in seconds)
            
            - mediaFolderName:  Current folder name where media are saved
            
            - storageStatus:  Storage status
            
            - storageID:  Storage ID starting at 1
            
            - storageType:  Storage type
            
         
         */
        public init(videoOn: Bool, photoIntervalOn: Bool, usedStorageMib: Float, availableStorageMib: Float, totalStorageMib: Float, recordingTimeS: Float, mediaFolderName: String, storageStatus: StorageStatus, storageID: UInt32, storageType: StorageType) {
            self.init(componentID: 0, videoOn: videoOn, photoIntervalOn: photoIntervalOn, usedStorageMib: usedStorageMib, availableStorageMib: availableStorageMib, totalStorageMib: totalStorageMib, recordingTimeS: recordingTimeS, mediaFolderName: mediaFolderName, storageStatus: storageStatus, storageID: storageID, storageType: storageType)
        }

        public init(componentID: Int32, videoOn: Bool, photoIntervalOn: Bool, usedStorageMib: Float, availableStorageMib: Float, totalStorageMib: Float, recordingTimeS: Float, mediaFolderName: String, storageStatus: StorageStatus, storageID: UInt32, storageType: StorageType) {
            self.componentID = componentID
            self.videoOn = videoOn
            self.photoIntervalOn = photoIntervalOn
            self.usedStorageMib = usedStorageMib
            self.availableStorageMib = availableStorageMib
            self.totalStorageMib = totalStorageMib
            self.recordingTimeS = recordingTimeS
            self.mediaFolderName = mediaFolderName
            self.storageStatus = storageStatus
            self.storageID = storageID
            self.storageType = storageType
        }

        internal var rpcStatus: Mavsdk_Rpc_Camera_Storage {
            var rpcStatus = Mavsdk_Rpc_Camera_Storage()
            
                
            rpcStatus.videoOn = videoOn
                
            
            
                
            rpcStatus.photoIntervalOn = photoIntervalOn
                
            
            
                
            rpcStatus.usedStorageMib = usedStorageMib
                
            
            
                
            rpcStatus.availableStorageMib = availableStorageMib
                
            
            
                
            rpcStatus.totalStorageMib = totalStorageMib
                
            
            
                
            rpcStatus.recordingTimeS = recordingTimeS
                
            
            
                
            rpcStatus.mediaFolderName = mediaFolderName
                
            
            
                
            rpcStatus.storageStatus = storageStatus.rpcStorageStatus
                
            
            
                
            rpcStatus.storageID = storageID
                
            
            
                
            rpcStatus.storageType = storageType.rpcStorageType
                
            

            rpcStatus.componentID = componentID
            return rpcStatus
        }

        internal static func translateFromRpc(_ rpcStatus: Mavsdk_Rpc_Camera_Storage) -> Status {
            return Status(componentID: rpcStatus.componentID, videoOn: rpcStatus.videoOn, photoIntervalOn: rpcStatus.photoIntervalOn, usedStorageMib: rpcStatus.usedStorageMib, availableStorageMib: rpcStatus.availableStorageMib, totalStorageMib: rpcStatus.totalStorageMib, recordingTimeS: rpcStatus.recordingTimeS, mediaFolderName: rpcStatus.mediaFolderName, storageStatus: StorageStatus.translateFromRpc(rpcStatus.storageStatus), storageID: rpcStatus.storageID, storageType: StorageType.translateFromRpc(rpcStatus.storageType))
        }

        public static func == (lhs: Status, rhs: Status) -> Bool {
            return lhs.componentID == rhs.componentID
                && lhs.videoOn == rhs.videoOn
                && lhs.photoIntervalOn == rhs.photoIntervalOn
                && lhs.usedStorageMib == rhs.usedStorageMib
                && lhs.availableStorageMib == rhs.availableStorageMib
                && lhs.totalStorageMib == rhs.totalStorageMib
                && lhs.recordingTimeS == rhs.recordingTimeS
                && lhs.mediaFolderName == rhs.mediaFolderName
                && lhs.storageStatus == rhs.storageStatus
                && lhs.storageID == rhs.storageID
                && lhs.storageType == rhs.storageType
        }
    }

    /**
     Type to represent a setting option.
     */
    public struct Option: Equatable {
        public let optionID: String
        public let optionDescription: String

        

        /**
         Initializes a new `Option`.

         
         - Parameters:
            
            - optionID:  Name of the option (machine readable)
            
            - optionDescription:  Description of the option (human readable)
            
         
         */
        public init(optionID: String, optionDescription: String) {
            self.optionID = optionID
            self.optionDescription = optionDescription
        }

        internal var rpcOption: Mavsdk_Rpc_Camera_Option {
            var rpcOption = Mavsdk_Rpc_Camera_Option()
            
                
            rpcOption.optionID = optionID
                
            
            
                
            rpcOption.optionDescription = optionDescription
                
            

            return rpcOption
        }

        internal static func translateFromRpc(_ rpcOption: Mavsdk_Rpc_Camera_Option) -> Option {
            return Option(optionID: rpcOption.optionID, optionDescription: rpcOption.optionDescription)
        }

        public static func == (lhs: Option, rhs: Option) -> Bool {
            return lhs.optionID == rhs.optionID
                && lhs.optionDescription == rhs.optionDescription
        }
    }

    /**
     Type to represent a setting with a selected option.
     */
    public struct Setting: Equatable {
        public let settingID: String
        public let settingDescription: String
        public let option: Option
        public let isRange: Bool

        

        /**
         Initializes a new `Setting`.

         
         - Parameters:
            
            - settingID:  Name of a setting (machine readable)
            
            - settingDescription:  Description of the setting (human readable). This field is meant to be read from the drone, ignore it when setting.
            
            - option:  Selected option
            
            - isRange:  If option is given as a range. This field is meant to be read from the drone, ignore it when setting.
            
         
         */
        public init(settingID: String, settingDescription: String, option: Option, isRange: Bool) {
            self.settingID = settingID
            self.settingDescription = settingDescription
            self.option = option
            self.isRange = isRange
        }

        internal var rpcSetting: Mavsdk_Rpc_Camera_Setting {
            var rpcSetting = Mavsdk_Rpc_Camera_Setting()
            
                
            rpcSetting.settingID = settingID
                
            
            
                
            rpcSetting.settingDescription = settingDescription
                
            
            
                
            rpcSetting.option = option.rpcOption
                
            
            
                
            rpcSetting.isRange = isRange
                
            

            return rpcSetting
        }

        internal static func translateFromRpc(_ rpcSetting: Mavsdk_Rpc_Camera_Setting) -> Setting {
            return Setting(settingID: rpcSetting.settingID, settingDescription: rpcSetting.settingDescription, option: Option.translateFromRpc(rpcSetting.option), isRange: rpcSetting.isRange)
        }

        public static func == (lhs: Setting, rhs: Setting) -> Bool {
            return lhs.settingID == rhs.settingID
                && lhs.settingDescription == rhs.settingDescription
                && lhs.option == rhs.option
                && lhs.isRange == rhs.isRange
        }
    }

    /**
     Type to represent a setting with a list of options to choose from.
     */
    public struct SettingOptions: Equatable {
        public let componentID: Int32
        public let settingID: String
        public let settingDescription: String
        public let options: [Option]
        public let isRange: Bool

        

        /**
         Initializes a new `SettingOptions`.

         
         - Parameters:
            
            - settingID:  Name of the setting (machine readable)
            
            - settingDescription:  Description of the setting (human readable)
            
            - options:  List of options or if range [min, max] or [min, max, interval]
            
            - isRange:  If option is given as a range
            
         
         */
        public init(settingID: String, settingDescription: String, options: [Option], isRange: Bool) {
            self.init(componentID: 0, settingID: settingID, settingDescription: settingDescription, options: options, isRange: isRange)
        }

        public init(componentID: Int32, settingID: String, settingDescription: String, options: [Option], isRange: Bool) {
            self.componentID = componentID
            self.settingID = settingID
            self.settingDescription = settingDescription
            self.options = options
            self.isRange = isRange
        }

        internal var rpcSettingOptions: Mavsdk_Rpc_Camera_SettingOptions {
            var rpcSettingOptions = Mavsdk_Rpc_Camera_SettingOptions()
            
                
            rpcSettingOptions.settingID = settingID
                
            
            
                
            rpcSettingOptions.settingDescription = settingDescription
                
            
            
                
            rpcSettingOptions.options = options.map{ $0.rpcOption }
                
            
            
                
            rpcSettingOptions.isRange = isRange
                
            

            rpcSettingOptions.componentID = componentID
            return rpcSettingOptions
        }

        internal static func translateFromRpc(_ rpcSettingOptions: Mavsdk_Rpc_Camera_SettingOptions) -> SettingOptions {
            return SettingOptions(componentID: rpcSettingOptions.componentID, settingID: rpcSettingOptions.settingID, settingDescription: rpcSettingOptions.settingDescription, options: rpcSettingOptions.options.map{ Option.translateFromRpc($0) }, isRange: rpcSettingOptions.isRange)
        }

        public static func == (lhs: SettingOptions, rhs: SettingOptions) -> Bool {
            return lhs.componentID == rhs.componentID
                && lhs.settingID == rhs.settingID
                && lhs.settingDescription == rhs.settingDescription
                && lhs.options == rhs.options
                && lhs.isRange == rhs.isRange
        }
    }

    /**
     Type to represent a camera information.
     */
    public struct Information: Equatable {
        public let componentID: Int32
        public let vendorName: String
        public let modelName: String
        public let focalLengthMm: Float
        public let horizontalSensorSizeMm: Float
        public let verticalSensorSizeMm: Float
        public let horizontalResolutionPx: UInt32
        public let verticalResolutionPx: UInt32

        

        /**
         Initializes a new `Information`.

         
         - Parameters:
            
            - vendorName:  Name of the camera vendor
            
            - modelName:  Name of the camera model
            
            - focalLengthMm:  Focal length
            
            - horizontalSensorSizeMm:  Horizontal sensor size
            
            - verticalSensorSizeMm:  Vertical sensor size
            
            - horizontalResolutionPx:  Horizontal image resolution in pixels
            
            - verticalResolutionPx:  Vertical image resolution in pixels
            
         
         */
        public init(vendorName: String, modelName: String, focalLengthMm: Float, horizontalSensorSizeMm: Float, verticalSensorSizeMm: Float, horizontalResolutionPx: UInt32, verticalResolutionPx: UInt32) {
            self.init(componentID: 0, vendorName: vendorName, modelName: modelName, focalLengthMm: focalLengthMm, horizontalSensorSizeMm: horizontalSensorSizeMm, verticalSensorSizeMm: verticalSensorSizeMm, horizontalResolutionPx: horizontalResolutionPx, verticalResolutionPx: verticalResolutionPx)
        }

        public init(componentID: Int32, vendorName: String, modelName: String, focalLengthMm: Float, horizontalSensorSizeMm: Float, verticalSensorSizeMm: Float, horizontalResolutionPx: UInt32, verticalResolutionPx: UInt32) {
            self.componentID = componentID
            self.vendorName = vendorName
            self.modelName = modelName
            self.focalLengthMm = focalLengthMm
            self.horizontalSensorSizeMm = horizontalSensorSizeMm
            self.verticalSensorSizeMm = verticalSensorSizeMm
            self.horizontalResolutionPx = horizontalResolutionPx
            self.verticalResolutionPx = verticalResolutionPx
        }

        internal var rpcInformation: Mavsdk_Rpc_Camera_Information {
            var rpcInformation = Mavsdk_Rpc_Camera_Information()
            
                
            rpcInformation.vendorName = vendorName
                
            
            
                
            rpcInformation.modelName = modelName
                
            
            
                
            rpcInformation.focalLengthMm = focalLengthMm
                
            
            
                
            rpcInformation.horizontalSensorSizeMm = horizontalSensorSizeMm
                
            
            
                
            rpcInformation.verticalSensorSizeMm = verticalSensorSizeMm
                
            
            
                
            rpcInformation.horizontalResolutionPx = horizontalResolutionPx
                
            
            
                
            rpcInformation.verticalResolutionPx = verticalResolutionPx
                
            

            rpcInformation.componentID = componentID
            return rpcInformation
        }

        internal static func translateFromRpc(_ rpcInformation: Mavsdk_Rpc_Camera_Information) -> Information {
            return Information(componentID: rpcInformation.componentID, vendorName: rpcInformation.vendorName, modelName: rpcInformation.modelName, focalLengthMm: rpcInformation.focalLengthMm, horizontalSensorSizeMm: rpcInformation.horizontalSensorSizeMm, verticalSensorSizeMm: rpcInformation.verticalSensorSizeMm, horizontalResolutionPx: rpcInformation.horizontalResolutionPx, verticalResolutionPx: rpcInformation.verticalResolutionPx)
        }

        public static func == (lhs: Information, rhs: Information) -> Bool {
            return lhs.componentID == rhs.componentID
                && lhs.vendorName == rhs.vendorName
                && lhs.modelName == rhs.modelName
                && lhs.focalLengthMm == rhs.focalLengthMm
                && lhs.horizontalSensorSizeMm == rhs.horizontalSensorSizeMm
                && lhs.verticalSensorSizeMm == rhs.verticalSensorSizeMm
                && lhs.horizontalResolutionPx == rhs.horizontalResolutionPx
                && lhs.verticalResolutionPx == rhs.verticalResolutionPx
        }
    }


    /**
     Prepare the camera plugin (e.g. download the camera definition, etc).

     
     */
    @available(*, deprecated, message: "The packaged v4 server discovers cameras automatically; observe cameraInventory. This legacy call requires an older server.")
    public func prepare() -> Completable {
        return Completable.create { completable in
            let request = Mavsdk_Rpc_Camera_PrepareRequest()

            

            do {
                
                let response = self.service.prepare(request, callOptions: .init(timeLimit: .timeout(.seconds(15))))

                let result = try response.response.wait().cameraResult
                if (result.result == Mavsdk_Rpc_Camera_CameraResult.Result.success) {
                    completable(.completed)
                } else {
                    completable(.error(CameraError(code: CameraResult.Result.translateFromRpc(result.result), description: result.resultStr)))
                }
                
            } catch {
                completable(.error(LegacyRPCUnavailable.map(error, api: "Camera.prepare",
                    migration: "Observe cameraInventory for v4 discovery; preparing a legacy camera definition requires an older server.")))
            }

            return Disposables.create()
        }
    }

    /**
     Take one photo.

     
     */
    public func takePhoto() -> Completable {
        .deferred { self.takePhoto(componentID: self.commandCameraComponentID) }
    }

    /// Uses the v4 component-addressed request for this camera.
    public func takePhoto(componentID: Int32) -> Completable {
        if let error = Self.invalidComponentID(componentID) { return .error(error) }
        var request = Mavsdk_Rpc_Camera_TakePhotoRequest()
        request.componentID = componentID
        return checkedUnary(
            { self.service.takePhoto(request, callOptions: $0) },
            result: { $0.hasCameraResult ? $0.cameraResult : nil },
            decode: { _ in () }
        ).asCompletable()
    }

    /**
     Start photo timelapse with a given interval.

     - Parameter intervalS: Interval between photos (in seconds)
     
     */
    public func startPhotoInterval(intervalS: Float) -> Completable {
        .deferred { self.startPhotoInterval(componentID: self.commandCameraComponentID, intervalS: intervalS) }
    }

    /// Calls MAVSDK v4 for one explicitly identified camera component.
    public func startPhotoInterval(componentID: Int32, intervalS: Float) -> Completable {
        if let error = Self.invalidComponentID(componentID) { return .error(error) }
        var request = Mavsdk_Rpc_Camera_StartPhotoIntervalRequest()
        request.componentID = componentID
        request.intervalS = intervalS
        return checkedUnary(
            { self.service.startPhotoInterval(request, callOptions: $0) },
            result: { $0.hasCameraResult ? $0.cameraResult : nil },
            decode: { _ in () }
        ).asCompletable()
    }

    /**
     Stop a running photo timelapse.

     
     */
    public func stopPhotoInterval() -> Completable {
        .deferred { self.stopPhotoInterval(componentID: self.commandCameraComponentID) }
    }

    /// Uses the v4 component-addressed request for this camera.
    public func stopPhotoInterval(componentID: Int32) -> Completable {
        if let error = Self.invalidComponentID(componentID) { return .error(error) }
        var request = Mavsdk_Rpc_Camera_StopPhotoIntervalRequest()
        request.componentID = componentID
        return checkedUnary(
            { self.service.stopPhotoInterval(request, callOptions: $0) },
            result: { $0.hasCameraResult ? $0.cameraResult : nil },
            decode: { _ in () }
        ).asCompletable()
    }

    /**
     Start a video recording.

     
     */
    public func startVideo() -> Completable {
        .deferred { self.startVideo(componentID: self.commandCameraComponentID) }
    }

    /// Uses the v4 component-addressed request for this camera.
    public func startVideo(componentID: Int32) -> Completable {
        if let error = Self.invalidComponentID(componentID) { return .error(error) }
        var request = Mavsdk_Rpc_Camera_StartVideoRequest()
        request.componentID = componentID
        return checkedUnary(
            { self.service.startVideo(request, callOptions: $0) },
            result: { $0.hasCameraResult ? $0.cameraResult : nil },
            decode: { _ in () }
        ).asCompletable()
    }

    /**
     Stop a running video recording.

     
     */
    public func stopVideo() -> Completable {
        .deferred { self.stopVideo(componentID: self.commandCameraComponentID) }
    }

    /// Uses the v4 component-addressed request for this camera.
    public func stopVideo(componentID: Int32) -> Completable {
        if let error = Self.invalidComponentID(componentID) { return .error(error) }
        var request = Mavsdk_Rpc_Camera_StopVideoRequest()
        request.componentID = componentID
        return checkedUnary(
            { self.service.stopVideo(request, callOptions: $0) },
            result: { $0.hasCameraResult ? $0.cameraResult : nil },
            decode: { _ in () }
        ).asCompletable()
    }

    /**
     Start video streaming.

     
     */
    public func startVideoStreaming() -> Completable {
        .deferred { self.startVideoStreaming(componentID: self.commandCameraComponentID, streamID: 0) }
    }

    /// Uses the v4 component-addressed request for this camera.
    public func startVideoStreaming(componentID: Int32, streamID: Int32) -> Completable {
        if let error = Self.invalidComponentID(componentID) { return .error(error) }
        guard (0...255).contains(streamID) else {
            return .error(CameraError(code: .wrongArgument, description: "Invalid camera stream id."))
        }
        var request = Mavsdk_Rpc_Camera_StartVideoStreamingRequest()
        request.componentID = componentID
        request.streamID = streamID
        return checkedUnary(
            { self.service.startVideoStreaming(request, callOptions: $0) },
            result: { $0.hasCameraResult ? $0.cameraResult : nil },
            decode: { _ in () }
        ).asCompletable()
    }

    /**
     Stop current video streaming.

     
     */
    public func stopVideoStreaming() -> Completable {
        .deferred { self.stopVideoStreaming(componentID: self.commandCameraComponentID, streamID: 0) }
    }

    /// Uses the v4 component-addressed request for this camera.
    public func stopVideoStreaming(componentID: Int32, streamID: Int32) -> Completable {
        if let error = Self.invalidComponentID(componentID) { return .error(error) }
        guard (0...255).contains(streamID) else {
            return .error(CameraError(code: .wrongArgument, description: "Invalid camera stream id."))
        }
        var request = Mavsdk_Rpc_Camera_StopVideoStreamingRequest()
        request.componentID = componentID
        request.streamID = streamID
        return checkedUnary(
            { self.service.stopVideoStreaming(request, callOptions: $0) },
            result: { $0.hasCameraResult ? $0.cameraResult : nil },
            decode: { _ in () }
        ).asCompletable()
    }

    /**
     Set camera mode.

     - Parameter mode: Camera mode to set
     
     */
    public func setMode(mode: Mode) -> Completable {
        .deferred { self.setMode(componentID: self.commandCameraComponentID, mode: mode) }
    }

    /// Calls MAVSDK v4 for one explicitly identified camera component.
    public func setMode(componentID: Int32, mode: Mode) -> Completable {
        if let error = Self.invalidComponentID(componentID) { return .error(error) }
        var request = Mavsdk_Rpc_Camera_SetModeRequest()
        request.componentID = componentID
        request.mode = mode.rpcMode
        return checkedUnary(
            { self.service.setMode(request, callOptions: $0) },
            result: { $0.hasCameraResult ? $0.cameraResult : nil },
            decode: { _ in () }
        ).asCompletable()
    }

    /**
     List photos available on the camera.

     - Parameter photosRange: Which photos should be listed (all or since connection)
     
     */
    /// Uses the legacy selection, or discovers the component when only one camera is available.
    public func listPhotos(photosRange: PhotosRange) -> Single<[CaptureInfo]> {
        Single.deferred {
            if let selected = self.selectedCameraComponentID {
                return self.listPhotos(componentID: selected, photosRange: photosRange)
            }
            return self.cameraInventory.take(1).timeout(.seconds(15), scheduler: self.scheduler).asSingle().flatMap { cameras in
                guard cameras.count == 1, let camera = cameras.first, camera.componentID > 0 else {
                    return .error(RuntimeCameraError("Choose a camera component explicitly"))
                }
                return self.listPhotos(componentID: camera.componentID, photosRange: photosRange)
            }
        }
    }

    /// Lists capture metadata for an explicitly selected component.
    /// An unresponsive component fails with a transport deadline instead of waiting indefinitely.
    public func listPhotos(componentID: Int32, photosRange: PhotosRange) -> Single<[CaptureInfo]> {
        listPhotos(componentID: componentID, photosRange: photosRange, timeout: .seconds(15))
    }

    internal func listPhotos(
        componentID: Int32, photosRange: PhotosRange, timeout: TimeAmount
    ) -> Single<[CaptureInfo]> {
        guard (1...255).contains(componentID) else {
            return .error(RuntimeCameraError("Invalid camera component ID"))
        }
        return Single<[CaptureInfo]>.create { single in
            var request = Mavsdk_Rpc_Camera_ListPhotosRequest()
            request.componentID = componentID
            request.photosRange = photosRange.rpcPhotosRange
            let call = self.service.listPhotos(request, callOptions: CallOptions(timeLimit: .timeout(timeout)))
            call.response.whenComplete { response in
                switch response {
                case .failure(let error):
                    single(.failure(error))
                case .success(let reply):
                    guard reply.hasCameraResult else {
                        single(.failure(RuntimeCameraError("Missing list photos result")))
                        return
                    }
                    let result = CameraResult.translateFromRpc(reply.cameraResult)
                    guard result.result == .success else {
                        single(.failure(CameraError(code: result.result, description: result.resultStr)))
                        return
                    }
                    single(.success(reply.captureInfos.map(CaptureInfo.translateFromRpc)))
                }
            }
            return Disposables.create { call.cancel(promise: nil) }
        }.observe(on: scheduler)
    }

    /// An observation with the source camera's component ID.
    public struct Observation<Value> {
        public let componentID: Int32
        public let value: Value
    }

    private func checkedStream<Request, Reply, Value>(
        start: @escaping (@escaping (Reply) -> Void) -> ServerStreamingCall<Request, Reply>,
        decode: @escaping (Reply) throws -> Value
    ) -> Observable<Value> {
        Observable<Value>.create { observer in
            var failed = false
            let call = start { reply in
                guard !failed else { return }
                do { observer.onNext(try decode(reply)) }
                catch {
                    failed = true
                    observer.onError(error)
                }
            }
            call.status.whenComplete { result in
                guard !failed else { return }
                switch result {
                case .success(let status) where status.code == .ok: observer.onCompleted()
                case .success(let status): observer.onError(status)
                case .failure(let error): observer.onError(error)
                }
            }
            return Disposables.create { call.cancel(promise: nil) }
        }.observe(on: scheduler).share(replay: 1)
    }

    /**
     Subscribe to camera mode updates.
     */
    public lazy var mode: Observable<Mode> = modeByComponent.map(\.value)

    public lazy var modeByComponent: Observable<Observation<Mode>> =
        checkedStream(start: { [service] in service.subscribeMode(.init(), handler: $0) }) {
            guard $0.hasUpdate else { throw RuntimeCameraError("Missing mode update") }
            return Observation(componentID: $0.update.componentID, value: Mode.translateFromRpc($0.update.mode))
        }


    /// Camera inventory snapshots, in the order reported by the server.
    public lazy var cameraInventory: Observable<[Information]> =
        checkedStream(start: { [service] in service.subscribeCameraList(.init(), handler: $0) }) {
            guard $0.hasCameraList else { throw RuntimeCameraError("Missing camera inventory") }
            return $0.cameraList.cameras.map(Information.translateFromRpc)
        }

    /// Compatibility projection: emits each item from each inventory snapshot.
    public lazy var information: Observable<Information> =
        cameraInventory.flatMap { Observable.from($0) }

    /**
     Subscribe to video stream info updates.
     */
    public lazy var videoStreamInfo: Observable<VideoStreamInfo> = videoStreamInfoByComponent.map(\.value)

    /// Read-only stream metadata, with the component and stream identifiers kept separate.
    public lazy var videoStreamInfoByComponent: Observable<Observation<VideoStreamInfo>> =
        checkedStream(start: { [service] in service.subscribeVideoStreamInfo(.init(), handler: $0) }) {
            guard $0.hasUpdate else { throw RuntimeCameraError("Missing video metadata update") }
            guard $0.update.hasVideoStreamInfo else { throw RuntimeCameraError("Missing video metadata") }
            return Observation(componentID: $0.update.componentID,
                               value: VideoStreamInfo.translateFromRpc($0.update.videoStreamInfo))
        }

    /**
     Subscribe to capture info updates.
     */
    public lazy var captureInfo: Observable<CaptureInfo> = createCaptureInfoObservable()



    private func createCaptureInfoObservable() -> Observable<CaptureInfo> {
        checkedStream(start: { [service] in service.subscribeCaptureInfo(.init(), handler: $0) }) {
            guard $0.hasCaptureInfo else { throw RuntimeCameraError("Missing capture metadata") }
            return CaptureInfo.translateFromRpc($0.captureInfo)
        }
    }


    /**
     Subscribe to camera status updates.
     */
    public lazy var status: Observable<Status> = storageByComponent.map(\.value)

    /// Read-only storage reports with the emitting component ID.
    public lazy var storageByComponent: Observable<Observation<Status>> =
        checkedStream(start: { [service] in service.subscribeStorage(.init(), handler: $0) }) {
            guard $0.hasUpdate else { throw RuntimeCameraError("Missing storage update") }
            guard $0.update.hasStorage else { throw RuntimeCameraError("Missing storage report") }
            return Observation(componentID: $0.update.componentID, value: Status.translateFromRpc($0.update.storage))
        }


    /**
     Get the list of current camera settings.
     */
    public lazy var currentSettings: Observable<[Setting]> = currentSettingsByComponent.map(\.value)

    public lazy var currentSettingsByComponent: Observable<Observation<[Setting]>> =
        checkedStream(start: { [service] in service.subscribeCurrentSettings(.init(), handler: $0) }) {
            guard $0.hasUpdate else { throw RuntimeCameraError("Missing currentSettings update") }
            return Observation(componentID: $0.update.componentID, value: $0.update.currentSettings.map(Setting.translateFromRpc))
        }


    /**
     Get the list of settings that can be changed.
     */
    public lazy var possibleSettingOptions: Observable<[SettingOptions]> = possibleSettingOptionsByComponent.map(\.value)

    public lazy var possibleSettingOptionsByComponent: Observable<Observation<[SettingOptions]>> =
        checkedStream(start: { [service] in service.subscribePossibleSettingOptions(.init(), handler: $0) }) {
            guard $0.hasUpdate else { throw RuntimeCameraError("Missing possibleSettingOptions update") }
            return Observation(componentID: $0.update.componentID, value: $0.update.settingOptions.map(SettingOptions.translateFromRpc))
        }

    /**
     Set a setting to some value.

     Only setting_id of setting and option_id of option needs to be set.

     - Parameter setting: Desired setting
     
     */
    public func setSetting(setting: Setting) -> Completable {
        .deferred { self.setSetting(componentID: self.commandCameraComponentID, setting: setting) }
    }

    /// Calls MAVSDK v4 for one explicitly identified camera component.
    public func setSetting(componentID: Int32, setting: Setting) -> Completable {
        if let error = Self.invalidComponentID(componentID) { return .error(error) }
        var request = Mavsdk_Rpc_Camera_SetSettingRequest()
        request.componentID = componentID
        request.setting = setting.rpcSetting
        return checkedUnary(
            { self.service.setSetting(request, callOptions: $0) },
            result: { $0.hasCameraResult ? $0.cameraResult : nil },
            decode: { _ in () }
        ).asCompletable()
    }

    /**
     Get a setting.

     Only setting_id of setting needs to be set.

     - Parameter setting: Requested setting
     
     */
    public func getSetting(setting: Setting) -> Single<Setting> {
        .deferred { self.getSetting(componentID: self.commandCameraComponentID, setting: setting) }
    }

    /// Calls MAVSDK v4 for one explicitly identified camera component.
    public func getSetting(componentID: Int32, setting: Setting) -> Single<Setting> {
        if let error = Self.invalidComponentID(componentID) { return .error(error) }
        var request = Mavsdk_Rpc_Camera_GetSettingRequest()
        request.componentID = componentID
        request.setting = setting.rpcSetting
        return checkedUnary(
            { self.service.getSetting(request, callOptions: $0) },
            result: { $0.hasCameraResult ? $0.cameraResult : nil },
            decode: { reply in
                guard reply.hasSetting else { throw RuntimeCameraError("Missing camera setting") }
                return Setting.translateFromRpc(reply.setting)
            }
        )
    }

    /**
     Format storage (e.g. SD card) in camera.

     This will delete all content of the camera storage!

     
     */
    public func formatStorage() -> Completable {
        .deferred { self.formatStorage(componentID: self.commandCameraComponentID, storageID: 1) }
    }

    /// Uses the v4 component-addressed request for this camera.
    public func formatStorage(componentID: Int32, storageID: Int32) -> Completable {
        if let error = Self.invalidComponentID(componentID) { return .error(error) }
        guard (1...255).contains(storageID) else {
            return .error(CameraError(code: .wrongArgument, description: "Invalid camera storage id."))
        }
        var request = Mavsdk_Rpc_Camera_FormatStorageRequest()
        request.componentID = componentID
        request.storageID = storageID
        return checkedUnary(
            { self.service.formatStorage(request, callOptions: $0) },
            result: { $0.hasCameraResult ? $0.cameraResult : nil },
            decode: { _ in () }
        ).asCompletable()
    }

    /**
     Select current camera .

     Bind the plugin instance to a specific camera_id

     - Parameter cameraID: Id of camera to be selected
     
     */
    /// Sets the camera for this client's convenience calls. This no longer changes native server-wide state.
    /// Pass a component ID directly to explicit overloads for cameras outside the six legacy slots.
    public func selectCamera(cameraID: Int32) -> Completable {
        Completable.deferred {
            guard (0...5).contains(cameraID) else {
                return .error(CameraError(code: .wrongArgument, description: "Legacy camera index must be in 0...5."))
            }
            self.cameraSelectionLock.lock()
            self.cameraSelection = Self.primaryCameraComponentID + cameraID
            self.cameraSelectionLock.unlock()
            return .empty()
        }
    }
}