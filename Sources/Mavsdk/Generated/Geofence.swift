import Foundation
import RxSwift
import GRPC
import NIO

/**
 Enable setting a geofence.
 */
public class Geofence {
    private let service: Mavsdk_Rpc_Geofence_GeofenceServiceClient
    private let scheduler: SchedulerType
    private let clientEventLoopGroup: EventLoopGroup

    /**
     Initializes a new `Geofence` plugin.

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
        let service = Mavsdk_Rpc_Geofence_GeofenceServiceClient(channel: channel)

        self.init(service: service, scheduler: scheduler, eventLoopGroup: eventLoopGroup)
    }

    init(service: Mavsdk_Rpc_Geofence_GeofenceServiceClient, scheduler: SchedulerType, eventLoopGroup: EventLoopGroup) {
        self.service = service
        self.scheduler = scheduler
        self.clientEventLoopGroup = eventLoopGroup
    }

    public struct RuntimeGeofenceError: Error {
        public let description: String

        init(_ description: String) {
            self.description = description
        }
    }

    
    public struct GeofenceError: Error {
        public let code: Geofence.GeofenceResult.Result
        public let description: String
    }
    


    /**
     Point type.
     */
    public struct Point: Equatable {
        public let latitudeDeg: Double
        public let longitudeDeg: Double

        

        /**
         Initializes a new `Point`.

         
         - Parameters:
            
            - latitudeDeg:  Latitude in degrees (range: -90 to +90)
            
            - longitudeDeg:  Longitude in degrees (range: -180 to +180)
            
         
         */
        public init(latitudeDeg: Double, longitudeDeg: Double) {
            self.latitudeDeg = latitudeDeg
            self.longitudeDeg = longitudeDeg
        }

        internal var rpcPoint: Mavsdk_Rpc_Geofence_Point {
            var rpcPoint = Mavsdk_Rpc_Geofence_Point()
            
                
            rpcPoint.latitudeDeg = latitudeDeg
                
            
            
                
            rpcPoint.longitudeDeg = longitudeDeg
                
            

            return rpcPoint
        }

        internal static func translateFromRpc(_ rpcPoint: Mavsdk_Rpc_Geofence_Point) -> Point {
            return Point(latitudeDeg: rpcPoint.latitudeDeg, longitudeDeg: rpcPoint.longitudeDeg)
        }

        public static func == (lhs: Point, rhs: Point) -> Bool {
            return lhs.latitudeDeg == rhs.latitudeDeg
                && lhs.longitudeDeg == rhs.longitudeDeg
        }
    }

    /**
     Polygon type.
     */
    public struct Polygon: Equatable {
        public let points: [Point]
        public let fenceType: FenceType

        
        

        /**
         Geofence polygon types.
         */
        public enum FenceType: Equatable {
            ///  Type representing an inclusion fence.
            case inclusion
            ///  Type representing an exclusion fence.
            case exclusion
            case UNRECOGNIZED(Int)

            internal var rpcFenceType: Mavsdk_Rpc_Geofence_Polygon.FenceType {
                switch self {
                case .inclusion:
                    return .inclusion
                case .exclusion:
                    return .exclusion
                case .UNRECOGNIZED(let i):
                    return .UNRECOGNIZED(i)
                }
            }

            internal static func translateFromRpc(_ rpcFenceType: Mavsdk_Rpc_Geofence_Polygon.FenceType) -> FenceType {
                switch rpcFenceType {
                case .inclusion:
                    return .inclusion
                case .exclusion:
                    return .exclusion
                case .UNRECOGNIZED(let i):
                    return .UNRECOGNIZED(i)
                }
            }
        }
        

        /**
         Initializes a new `Polygon`.

         
         - Parameters:
            
            - points:  Points defining the polygon
            
            - fenceType:  Fence type
            
         
         */
        public init(points: [Point], fenceType: FenceType) {
            self.points = points
            self.fenceType = fenceType
        }

        internal var rpcPolygon: Mavsdk_Rpc_Geofence_Polygon {
            var rpcPolygon = Mavsdk_Rpc_Geofence_Polygon()
            
                
            rpcPolygon.points = points.map{ $0.rpcPoint }
                
            
            
                
            rpcPolygon.fenceType = fenceType.rpcFenceType
                
            

            return rpcPolygon
        }

        internal static func translateFromRpc(_ rpcPolygon: Mavsdk_Rpc_Geofence_Polygon) -> Polygon {
            return Polygon(points: rpcPolygon.points.map{ Point.translateFromRpc($0) }, fenceType: FenceType.translateFromRpc(rpcPolygon.fenceType))
        }

        public static func == (lhs: Polygon, rhs: Polygon) -> Bool {
            return lhs.points == rhs.points
                && lhs.fenceType == rhs.fenceType
        }
    }

    /**
     Result type.
     */
    public struct GeofenceResult: Equatable {
        public let result: Result
        public let resultStr: String

        
        

        /**
         Possible results returned for geofence requests.
         */
        public enum Result: Equatable {
            ///  Unknown result.
            case unknown
            ///  Request succeeded.
            case success
            ///  Error.
            case error
            ///  Too many Polygon objects in the geofence.
            case tooManyGeofenceItems
            ///  Vehicle is busy.
            case busy
            ///  Request timed out.
            case timeout
            ///  Invalid argument.
            case invalidArgument
            ///  No system connected.
            case noSystem
            case UNRECOGNIZED(Int)

            internal var rpcResult: Mavsdk_Rpc_Geofence_GeofenceResult.Result {
                switch self {
                case .unknown:
                    return .unknown
                case .success:
                    return .success
                case .error:
                    return .error
                case .tooManyGeofenceItems:
                    return .tooManyGeofenceItems
                case .busy:
                    return .busy
                case .timeout:
                    return .timeout
                case .invalidArgument:
                    return .invalidArgument
                case .noSystem:
                    return .noSystem
                case .UNRECOGNIZED(let i):
                    return .UNRECOGNIZED(i)
                }
            }

            internal static func translateFromRpc(_ rpcResult: Mavsdk_Rpc_Geofence_GeofenceResult.Result) -> Result {
                switch rpcResult {
                case .unknown:
                    return .unknown
                case .success:
                    return .success
                case .error:
                    return .error
                case .tooManyGeofenceItems:
                    return .tooManyGeofenceItems
                case .busy:
                    return .busy
                case .timeout:
                    return .timeout
                case .invalidArgument:
                    return .invalidArgument
                case .noSystem:
                    return .noSystem
                case .UNRECOGNIZED(let i):
                    return .UNRECOGNIZED(i)
                }
            }
        }
        

        /**
         Initializes a new `GeofenceResult`.

         
         - Parameters:
            
            - result:  Result enum value
            
            - resultStr:  Human-readable English string describing the result
            
         
         */
        public init(result: Result, resultStr: String) {
            self.result = result
            self.resultStr = resultStr
        }

        internal var rpcGeofenceResult: Mavsdk_Rpc_Geofence_GeofenceResult {
            var rpcGeofenceResult = Mavsdk_Rpc_Geofence_GeofenceResult()
            
                
            rpcGeofenceResult.result = result.rpcResult
                
            
            
                
            rpcGeofenceResult.resultStr = resultStr
                
            

            return rpcGeofenceResult
        }

        internal static func translateFromRpc(_ rpcGeofenceResult: Mavsdk_Rpc_Geofence_GeofenceResult) -> GeofenceResult {
            return GeofenceResult(result: Result.translateFromRpc(rpcGeofenceResult.result), resultStr: rpcGeofenceResult.resultStr)
        }

        public static func == (lhs: GeofenceResult, rhs: GeofenceResult) -> Bool {
            return lhs.result == rhs.result
                && lhs.resultStr == rhs.resultStr
        }
    }


    /**
     Upload a geofence.

     Polygons are uploaded to a drone. Once uploaded, the geofence will remain
     on the drone even if a connection is lost.

     - Parameter polygons: Polygon(s) representing the geofence(s)
     
     */
    public func uploadGeofence(polygons: [Polygon]) -> Completable {
        uploadGeofence(polygons: polygons, circles: [])
    }

    public struct Circle: Equatable {
        public let center: Point
        public let radiusM: Float
        public let fenceType: Polygon.FenceType

        public init(center: Point, radiusM: Float, fenceType: Polygon.FenceType) {
            self.center = center
            self.radiusM = radiusM
            self.fenceType = fenceType
        }
    }

    /// Encodes polygons and circles in the v4 geofence data envelope.
    /// An empty specification is rejected; clearing is a separate operation.
    public func uploadGeofence(polygons: [Polygon], circles: [Circle]) -> Completable {
        func valid(_ p: Point) -> Bool {
            (-90...90).contains(p.latitudeDeg) && (-180...180).contains(p.longitudeDeg)
        }
        func known(_ type: Polygon.FenceType) -> Bool {
            type == .inclusion || type == .exclusion
        }
        guard !polygons.isEmpty || !circles.isEmpty else {
            return .error(RuntimeGeofenceError("An empty geofence is not an upload."))
        }
        guard polygons.allSatisfy({ $0.points.count >= 3 && $0.points.allSatisfy(valid) && known($0.fenceType) }),
              circles.allSatisfy({ valid($0.center) && $0.radiusM.isFinite && $0.radiusM > 0 && known($0.fenceType) }) else {
            return .error(RuntimeGeofenceError("Invalid geofence geometry or type."))
        }
        return Completable.create { completable in
            let request = Mavsdk_Rpc_Geofence_UploadGeofenceRequest.with {
                $0.geofenceData = .with {
                    $0.polygons = polygons.map(\.rpcPolygon)
                    $0.circles = circles.map { circle in
                        .with {
                            $0.point = circle.center.rpcPoint
                            $0.radius = circle.radiusM
                            $0.fenceType = circle.fenceType.rpcFenceType
                        }
                    }
                }
            }
            let call = self.service.uploadGeofence(request, callOptions: .init(timeLimit: .timeout(.seconds(30))))
            call.response.whenComplete { response in
                switch response {
                case .failure(let error):
                    completable(.error(error))
                case .success(let reply):
                    guard reply.hasGeofenceResult else {
                        completable(.error(RuntimeGeofenceError("Missing upload result.")))
                        return
                    }
                    let result = reply.geofenceResult
                    if result.result == .success { completable(.completed) }
                    else { completable(.error(GeofenceError(code: GeofenceResult.Result.translateFromRpc(result.result), description: result.resultStr))) }
                }
            }
            return Disposables.create { call.cancel(promise: nil) }
        }
    }

    /// A readback of the boundaries reported by the server; does not change any fence.
    public struct Boundaries: Equatable {
        public let polygons: [Polygon]
        public let circles: [Circle]
    }

    /// Reads the current v4 geofence, including native circles.
    /// An explicitly empty boundary set is valid; a missing payload is not.
    public func downloadGeofence() -> Single<Boundaries> {
        Single.create { receiver in
            let call: UnaryCall<Mavsdk_Rpc_Geofence_DownloadGeofenceRequest, Mavsdk_Rpc_Geofence_DownloadGeofenceResponse> =
                self.service.makeUnaryCall(
                    path: "/mavsdk.rpc.geofence.GeofenceService/DownloadGeofence", request: .init(),
                    callOptions: .init(timeLimit: .timeout(.seconds(30))))
            call.response.whenComplete { response in
                receiver(response.flatMap { reply in
                    guard let rawResult = reply.geofenceResult else {
                        return .failure(RuntimeGeofenceError("Missing download result."))
                    }
                    let result = GeofenceResult.translateFromRpc(rawResult)
                    guard result.result == .success else {
                        return .failure(GeofenceError(code: result.result, description: result.resultStr))
                    }
                    guard let data = reply.geofenceData else {
                        return .failure(RuntimeGeofenceError("Missing downloaded boundaries."))
                    }
                    return Result {
                        let circles = try data.circles.map { circle in
                            guard let center = circle.point else {
                                throw RuntimeGeofenceError("Missing circle center.")
                            }
                            return Circle(center: Point.translateFromRpc(center), radiusM: circle.radius,
                                          fenceType: Polygon.FenceType.translateFromRpc(circle.fenceType))
                        }
                        return Boundaries(polygons: data.polygons.map(Polygon.translateFromRpc), circles: circles)
                    }
                })
            }
            return Disposables.create { call.cancel(promise: nil) }
        }
    }

    /**
     Clear all geofences saved on the vehicle.

     
     */
    public func clearGeofence() -> Completable {
        return Completable.create { completable in
            let request = Mavsdk_Rpc_Geofence_ClearGeofenceRequest()

            

            do {
                
                let response = self.service.clearGeofence(request)

                let result = try response.response.wait().geofenceResult
                if (result.result == Mavsdk_Rpc_Geofence_GeofenceResult.Result.success) {
                    completable(.completed)
                } else {
                    completable(.error(GeofenceError(code: GeofenceResult.Result.translateFromRpc(result.result), description: result.resultStr)))
                }
                
            } catch {
                completable(.error(error))
            }

            return Disposables.create()
        }
    }
}