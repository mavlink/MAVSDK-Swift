import Foundation
import RxSwift
import GRPC
import NIO

/**
 Allow to download log files from the vehicle after a flight is complete.
 For log streaming during flight check the logging plugin.
 */
public class LogFiles {
    private let service: Mavsdk_Rpc_LogFiles_LogFilesServiceClient
    private let scheduler: SchedulerType
    private let clientEventLoopGroup: EventLoopGroup

    /**
     Initializes a new `LogFiles` plugin.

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
        let service = Mavsdk_Rpc_LogFiles_LogFilesServiceClient(channel: channel)

        self.init(service: service, scheduler: scheduler, eventLoopGroup: eventLoopGroup)
    }

    init(service: Mavsdk_Rpc_LogFiles_LogFilesServiceClient, scheduler: SchedulerType, eventLoopGroup: EventLoopGroup) {
        self.service = service
        self.scheduler = scheduler
        self.clientEventLoopGroup = eventLoopGroup
    }

    public struct RuntimeLogFilesError: Error {
        public let description: String

        init(_ description: String) {
            self.description = description
        }
    }

    
    public struct LogFilesError: Error {
        public let code: LogFiles.LogFilesResult.Result
        public let description: String
    }
    


    /**
     Progress data coming when downloading a log file.
     */
    public struct ProgressData: Equatable {
        public let progress: Float

        

        /**
         Initializes a new `ProgressData`.

         
         - Parameter progress:  Progress from 0 to 1
         
         */
        public init(progress: Float) {
            self.progress = progress
        }

        internal var rpcProgressData: Mavsdk_Rpc_LogFiles_ProgressData {
            var rpcProgressData = Mavsdk_Rpc_LogFiles_ProgressData()
            
                
            rpcProgressData.progress = progress
                
            

            return rpcProgressData
        }

        internal static func translateFromRpc(_ rpcProgressData: Mavsdk_Rpc_LogFiles_ProgressData) -> ProgressData {
            return ProgressData(progress: rpcProgressData.progress)
        }

        public static func == (lhs: ProgressData, rhs: ProgressData) -> Bool {
            return lhs.progress == rhs.progress
        }
    }

    /**
     Log file entry type.
     */
    public struct Entry: Equatable {
        public let id: UInt32
        public let date: String
        public let sizeBytes: UInt32

        

        /**
         Initializes a new `Entry`.

         
         - Parameters:
            
            - id:  ID of the log file, to specify a file to be downloaded
            
            - date:  Date of the log file in UTC in ISO 8601 format "yyyy-mm-ddThh:mm:ssZ"
            
            - sizeBytes:  Size of file in bytes
            
         
         */
        public init(id: UInt32, date: String, sizeBytes: UInt32) {
            self.id = id
            self.date = date
            self.sizeBytes = sizeBytes
        }

        internal var rpcEntry: Mavsdk_Rpc_LogFiles_Entry {
            var rpcEntry = Mavsdk_Rpc_LogFiles_Entry()
            
                
            rpcEntry.id = id
                
            
            
                
            rpcEntry.date = date
                
            
            
                
            rpcEntry.sizeBytes = sizeBytes
                
            

            return rpcEntry
        }

        internal static func translateFromRpc(_ rpcEntry: Mavsdk_Rpc_LogFiles_Entry) -> Entry {
            return Entry(id: rpcEntry.id, date: rpcEntry.date, sizeBytes: rpcEntry.sizeBytes)
        }

        public static func == (lhs: Entry, rhs: Entry) -> Bool {
            return lhs.id == rhs.id
                && lhs.date == rhs.date
                && lhs.sizeBytes == rhs.sizeBytes
        }
    }

    /**
     Result type.
     */
    public struct LogFilesResult: Equatable {
        public let result: Result
        public let resultStr: String

        
        

        /**
         Possible results returned for calibration commands
         */
        public enum Result: Equatable, CustomStringConvertible {
            ///  Unknown result.
            case unknown
            ///  Request succeeded.
            case success
            ///  Progress update.
            case next
            ///  No log files found.
            case noLogfiles
            ///  A timeout happened.
            case timeout
            ///  Invalid argument.
            case invalidArgument
            ///  File open failed.
            case fileOpenFailed
            ///  No system is connected.
            case noSystem
            public static var cancelled: Self { .UNRECOGNIZED(8) }
            case UNRECOGNIZED(Int)

            public var description: String { String(describing: rpcResult) }

            internal var rpcResult: Mavsdk_Rpc_LogFiles_LogFilesResult.Result {
                switch self {
                case .unknown:
                    return .unknown
                case .success:
                    return .success
                case .next:
                    return .next
                case .noLogfiles:
                    return .noLogfiles
                case .timeout:
                    return .timeout
                case .invalidArgument:
                    return .invalidArgument
                case .fileOpenFailed:
                    return .fileOpenFailed
                case .noSystem:
                    return .noSystem
                case .UNRECOGNIZED(let i):
                    return .init(rawValue: i) ?? .UNRECOGNIZED(i)
                }
            }

            internal static func translateFromRpc(_ rpcResult: Mavsdk_Rpc_LogFiles_LogFilesResult.Result) -> Result {
                switch rpcResult {
                case .unknown:
                    return .unknown
                case .success:
                    return .success
                case .next:
                    return .next
                case .noLogfiles:
                    return .noLogfiles
                case .timeout:
                    return .timeout
                case .invalidArgument:
                    return .invalidArgument
                case .fileOpenFailed:
                    return .fileOpenFailed
                case .noSystem:
                    return .noSystem
                case .cancelled:
                    return .cancelled
                case .UNRECOGNIZED(let i):
                    return .UNRECOGNIZED(i)
                }
            }
        }
        

        /**
         Initializes a new `LogFilesResult`.

         
         - Parameters:
            
            - result:  Result enum value
            
            - resultStr:  Human-readable English string describing the result
            
         
         */
        public init(result: Result, resultStr: String) {
            self.result = result
            self.resultStr = resultStr
        }

        internal var rpcLogFilesResult: Mavsdk_Rpc_LogFiles_LogFilesResult {
            var rpcLogFilesResult = Mavsdk_Rpc_LogFiles_LogFilesResult()
            
                
            rpcLogFilesResult.result = result.rpcResult
                
            
            
                
            rpcLogFilesResult.resultStr = resultStr
                
            

            return rpcLogFilesResult
        }

        internal static func translateFromRpc(_ rpcLogFilesResult: Mavsdk_Rpc_LogFiles_LogFilesResult) -> LogFilesResult {
            return LogFilesResult(result: Result.translateFromRpc(rpcLogFilesResult.result), resultStr: rpcLogFilesResult.resultStr)
        }

        public static func == (lhs: LogFilesResult, rhs: LogFilesResult) -> Bool {
            return lhs.result == rhs.result
                && lhs.resultStr == rhs.resultStr
        }
    }


    private static func checkedResult(
        _ value: Mavsdk_Rpc_LogFiles_LogFilesResult, present: Bool
    ) throws -> LogFilesResult {
        guard present else { throw RuntimeLogFilesError("Missing log service result") }
        return LogFilesResult.translateFromRpc(value)
    }

    private static func requireSuccess(_ result: LogFilesResult) throws {
        guard result.result == .success else {
            throw LogFilesError(code: result.result, description: result.resultStr)
        }
    }

    /// List available log files.
    public func getEntries() -> Single<[Entry]> {
        Single.create { single in
            let call = self.service.getEntries(.init())
            call.response.whenComplete { outcome in
                single(outcome.flatMap { reply in
                    Result {
                        try Self.requireSuccess(Self.checkedResult(reply.logFilesResult, present: reply.hasLogFilesResult))
                        return reply.entries.map(Entry.translateFromRpc)
                    }
                })
            }
            return Disposables.create { call.cancel(promise: nil) }
        }
    }

    /// Stream download progress with a terminal result from the v4 service.
    public func downloadLogFile(entry: Entry, path: String) -> Observable<ProgressData> {
        Observable<ProgressData>.create { observer in
            let request = Mavsdk_Rpc_LogFiles_SubscribeDownloadLogFileRequest.with {
                $0.entry = entry.rpcEntry
                $0.path = path
            }
            // Handlers and terminal status execute on the gRPC call's event loop.
            var finished = false
            var receivedSuccess = false
            let call = self.service.subscribeDownloadLogFile(request) { reply in
                guard !finished, !receivedSuccess else { return }
                do {
                    let result = try Self.checkedResult(reply.logFilesResult, present: reply.hasLogFilesResult)
                    switch result.result {
                    case .success:
                        receivedSuccess = true
                    case .next:
                        guard reply.hasProgress else { throw RuntimeLogFilesError("Missing log download progress") }
                        observer.onNext(ProgressData.translateFromRpc(reply.progress))
                    default:
                        throw LogFilesError(code: result.result, description: result.resultStr)
                    }
                } catch {
                    finished = true
                    observer.onError(error)
                }
            }
            call.status.whenComplete { status in
                guard !finished else { return }
                finished = true
                switch status {
                case .success(let value) where value.code == .ok && receivedSuccess:
                    observer.onCompleted()
                case .success(let value) where value.code == .ok:
                    observer.onError(RuntimeLogFilesError("Log stream closed without a terminal result"))
                case .success(let value):
                    observer.onError(value)
                case .failure(let error):
                    observer.onError(error)
                }
            }
            return Disposables.create { call.cancel(promise: nil) }
        }.observe(on: scheduler).share(replay: 1)
    }

    /// Compatibility adapter for callers of the removed unary RPC.
    @available(*, deprecated, message: "Use the Observable overload for v4 download progress.")
    public func downloadLogFile(entry: Entry, path: String) -> Single<ProgressData> {
        let updates: Observable<ProgressData> = downloadLogFile(entry: entry, path: path)
        return updates.ignoreElements().asCompletable().andThen(.just(ProgressData(progress: 1)))
    }

    /// Ask the v4 server to cancel an ongoing download.
    public func cancelDownloadLogFile() -> Completable {
        Completable.create { observer in
            let call = self.service.cancelDownloadLogFile(.init())
            call.response.whenComplete { outcome in
                do {
                    let reply = try outcome.get()
                    try Self.requireSuccess(Self.checkedResult(reply.logFilesResult, present: reply.hasLogFilesResult))
                    observer(.completed)
                } catch {
                    observer(.error(error))
                }
            }
            return Disposables.create { call.cancel(promise: nil) }
        }
    }

    /// Erase all log files.
    public func eraseAllLogFiles() -> Completable {
        Completable.create { observer in
            let call = self.service.eraseAllLogFiles(.init())
            call.response.whenComplete { outcome in
                do {
                    let reply = try outcome.get()
                    try Self.requireSuccess(Self.checkedResult(reply.logFilesResult, present: reply.hasLogFilesResult))
                    observer(.completed)
                } catch {
                    observer(.error(error))
                }
            }
            return Disposables.create { call.cancel(promise: nil) }
        }
    }
}
