import Foundation
import RxSwift
import GRPC
import NIO

/**
 Implements file transfer functionality using MAVLink FTP.
 */
public class Ftp {
    private let service: Mavsdk_Rpc_Ftp_FtpServiceClient
    private let scheduler: SchedulerType
    private let clientEventLoopGroup: EventLoopGroup

    /**
     Initializes a new `Ftp` plugin.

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
        let service = Mavsdk_Rpc_Ftp_FtpServiceClient(channel: channel)

        self.init(service: service, scheduler: scheduler, eventLoopGroup: eventLoopGroup)
    }

    init(service: Mavsdk_Rpc_Ftp_FtpServiceClient, scheduler: SchedulerType, eventLoopGroup: EventLoopGroup) {
        self.service = service
        self.scheduler = scheduler
        self.clientEventLoopGroup = eventLoopGroup
    }

    public struct RuntimeFtpError: Error {
        public let description: String

        init(_ description: String) {
            self.description = description
        }
    }

    
    public struct FtpError: Error {
        public let code: Ftp.FtpResult.Result
        public let description: String
    }
    


    /**
     Progress data type for file transfer.
     */
    public struct ProgressData: Equatable {
        public let bytesTransferred: UInt32
        public let totalBytes: UInt32

        

        /**
         Initializes a new `ProgressData`.

         
         - Parameters:
            
            - bytesTransferred:  The number of bytes already transferred.
            
            - totalBytes:  The total bytes to transfer.
            
         
         */
        public init(bytesTransferred: UInt32, totalBytes: UInt32) {
            self.bytesTransferred = bytesTransferred
            self.totalBytes = totalBytes
        }

        internal var rpcProgressData: Mavsdk_Rpc_Ftp_ProgressData {
            var rpcProgressData = Mavsdk_Rpc_Ftp_ProgressData()
            
                
            rpcProgressData.bytesTransferred = bytesTransferred
                
            
            
                
            rpcProgressData.totalBytes = totalBytes
                
            

            return rpcProgressData
        }

        internal static func translateFromRpc(_ rpcProgressData: Mavsdk_Rpc_Ftp_ProgressData) -> ProgressData {
            return ProgressData(bytesTransferred: rpcProgressData.bytesTransferred, totalBytes: rpcProgressData.totalBytes)
        }

        public static func == (lhs: ProgressData, rhs: ProgressData) -> Bool {
            return lhs.bytesTransferred == rhs.bytesTransferred
                && lhs.totalBytes == rhs.totalBytes
        }
    }

    /**
     Result type.
     */
    public struct FtpResult: Equatable {
        public let result: Result
        public let resultStr: String

        
        

        /**
         Possible results returned for FTP commands
         */
        public enum Result: Equatable, CustomStringConvertible {
            ///  Unknown result.
            case unknown
            ///  Success.
            case success
            ///  Intermediate message showing progress.
            case next
            ///  Timeout.
            case timeout
            ///  Operation is already in progress.
            case busy
            ///  File IO operation error.
            case fileIoError
            ///  File exists already.
            case fileExists
            ///  File does not exist.
            case fileDoesNotExist
            ///  File is write protected.
            case fileProtected
            ///  Invalid parameter.
            case invalidParameter
            ///  Unsupported command.
            case unsupported
            ///  General protocol error.
            case protocolError
            ///  No system connected.
            case noSystem
            /// Directory is not empty.
            public static var directoryNotEmpty: Self { .UNRECOGNIZED(13) }
            case UNRECOGNIZED(Int)

            public var description: String { String(describing: rpcResult) }

            internal var rpcResult: Mavsdk_Rpc_Ftp_FtpResult.Result {
                switch self {
                case .unknown:
                    return .unknown
                case .success:
                    return .success
                case .next:
                    return .next
                case .timeout:
                    return .timeout
                case .busy:
                    return .busy
                case .fileIoError:
                    return .fileIoError
                case .fileExists:
                    return .fileExists
                case .fileDoesNotExist:
                    return .fileDoesNotExist
                case .fileProtected:
                    return .fileProtected
                case .invalidParameter:
                    return .invalidParameter
                case .unsupported:
                    return .unsupported
                case .protocolError:
                    return .protocolError
                case .noSystem:
                    return .noSystem
                case .UNRECOGNIZED(let i):
                    return .init(rawValue: i) ?? .UNRECOGNIZED(i)
                }
            }

            internal static func translateFromRpc(_ rpcResult: Mavsdk_Rpc_Ftp_FtpResult.Result) -> Result {
                switch rpcResult {
                case .unknown:
                    return .unknown
                case .success:
                    return .success
                case .next:
                    return .next
                case .timeout:
                    return .timeout
                case .busy:
                    return .busy
                case .fileIoError:
                    return .fileIoError
                case .fileExists:
                    return .fileExists
                case .fileDoesNotExist:
                    return .fileDoesNotExist
                case .fileProtected:
                    return .fileProtected
                case .invalidParameter:
                    return .invalidParameter
                case .unsupported:
                    return .unsupported
                case .protocolError:
                    return .protocolError
                case .noSystem:
                    return .noSystem
                case .directoryNotEmpty:
                    return .directoryNotEmpty
                case .UNRECOGNIZED(let i):
                    return .UNRECOGNIZED(i)
                }
            }
        }
        

        /**
         Initializes a new `FtpResult`.

         
         - Parameters:
            
            - result:  Result enum value
            
            - resultStr:  Human-readable English string describing the result
            
         
         */
        public init(result: Result, resultStr: String) {
            self.result = result
            self.resultStr = resultStr
        }

        internal var rpcFtpResult: Mavsdk_Rpc_Ftp_FtpResult {
            var rpcFtpResult = Mavsdk_Rpc_Ftp_FtpResult()
            
                
            rpcFtpResult.result = result.rpcResult
                
            
            
                
            rpcFtpResult.resultStr = resultStr
                
            

            return rpcFtpResult
        }

        internal static func translateFromRpc(_ rpcFtpResult: Mavsdk_Rpc_Ftp_FtpResult) -> FtpResult {
            return FtpResult(result: Result.translateFromRpc(rpcFtpResult.result), resultStr: rpcFtpResult.resultStr)
        }

        public static func == (lhs: FtpResult, rhs: FtpResult) -> Bool {
            return lhs.result == rhs.result
                && lhs.resultStr == rhs.resultStr
        }
    }


    /**
     Resets FTP server in case there are stale open sessions.

     
     */
    @available(*, deprecated, message: "Use the v4 transfer lifecycle instead of assuming a server-wide FTP reset.")
    public func reset() -> Completable {
        return Completable.create { completable in
            let request = Mavsdk_Rpc_Ftp_ResetRequest()

            

            do {
                
                let response = self.service.reset(request, callOptions: .init(timeLimit: .timeout(.seconds(15))))

                let result = try response.response.wait().ftpResult
                if (result.result == Mavsdk_Rpc_Ftp_FtpResult.Result.success) {
                    completable(.completed)
                } else {
                    completable(.error(FtpError(code: FtpResult.Result.translateFromRpc(result.result), description: result.resultStr)))
                }
                
            } catch {
                completable(.error(LegacyRPCUnavailable.map(error, api: "Ftp.reset",
                    migration: "Use the v4 transfer lifecycle instead of assuming a server-wide FTP reset.")))
            }

            return Disposables.create()
        }
    }




    /**
     Downloads a file to local directory.
     */

    public func download(remoteFilePath: String, localDir: String) -> Observable<ProgressData> {
        download(remoteFilePath: remoteFilePath, localDir: localDir, useBurst: false)
    }

    /// The v4 burst flag is opt-in; the legacy overload preserves normal transfers.
    public func download(remoteFilePath: String, localDir: String, useBurst: Bool) -> Observable<ProgressData> {
        Observable.create { [service] observer in
            let request = Mavsdk_Rpc_Ftp_SubscribeDownloadRequest.with {
                $0.remoteFilePath = remoteFilePath
                $0.localDir = localDir
                $0.useBurst = useBurst
            }
            let call = service.subscribeDownload(request) { reply in
                guard reply.hasFtpResult else {
                    observer.onError(RuntimeFtpError("Missing download result."))
                    return
                }
                let result = FtpResult.translateFromRpc(reply.ftpResult)
                switch result.result {
                case .success:
                    observer.onCompleted()
                case .next:
                    guard reply.hasProgressData else {
                        observer.onError(RuntimeFtpError("Missing download progress."))
                        return
                    }
                    observer.onNext(ProgressData.translateFromRpc(reply.progressData))
                default:
                    observer.onError(FtpError(code: result.result, description: result.resultStr))
                }
            }
            call.status.whenComplete { outcome in
                switch outcome {
                case .failure(let error): observer.onError(error)
                case .success(let status):
                    if status.code == .ok { observer.onCompleted() }
                    else { observer.onError(status) }
                }
            }
            return Disposables.create { call.cancel(promise: nil) }
        }.share(replay: 1, scope: .whileConnected)
    }




    /**
     Uploads local file to remote directory.
     */

    public func upload(localFilePath: String, remoteDir: String) -> Observable<ProgressData> {
        return Observable.create { [unowned self] observer in
            var request = Mavsdk_Rpc_Ftp_SubscribeUploadRequest()

            
                
            request.localFilePath = localFilePath
                
            
                
            request.remoteDir = remoteDir
                
            

            let serverStreamingCall = self.service.subscribeUpload(request, handler: { (response) in

                
                     
                let upload = ProgressData.translateFromRpc(response.progressData)
                

                
                let result = FtpResult.translateFromRpc(response.ftpResult)

                switch (result.result) {
                case .success:
                    observer.onCompleted()
                case .next:
                    observer.onNext(upload)
                default:
                    observer.onError(FtpError(code: result.result, description: result.resultStr))
                }
                
            })

            return Disposables.create {
                serverStreamingCall.cancel(promise: nil)
            }
        }
        .retry { error in
            error.map {
                guard $0 is RuntimeFtpError else { throw $0 }
            }
        }
        .share(replay: 1)
    }

    /// A typed record from a v4.3.0 directory listing.
    public struct DirectoryEntry: Equatable {
        public enum Kind: Equatable {
            case unknown, file, directory, unrecognized(Int)
        }

        public let name: String
        public let kind: Kind
        public let sizeBytes: UInt64
        public let modificationTimeSeconds: UInt64?

        init(_ entry: Mavsdk_Rpc_Ftp_FilesystemEntry) {
            name = entry.name
            switch entry.entryType {
            case .unknown: kind = .unknown
            case .file: kind = .file
            case .directory: kind = .directory
            case .UNRECOGNIZED(let raw): kind = .unrecognized(raw)
            }
            sizeBytes = entry.sizeBytes
            modificationTimeSeconds = entry.modificationTimeS == 0 ? nil : entry.modificationTimeS
        }
    }

    /// Convenience projection of v4 directory entries to their names.
    public func listDirectory(remoteDir: String) -> Single<[String]> {
        directoryEntries(remoteDir: remoteDir).map { $0.map(\.name) }
    }

    /// List entry metadata in server order without transferring file content.
    public func directoryEntries(remoteDir: String) -> Single<[DirectoryEntry]> {
        Single.create { [service] single in
            let request = Mavsdk_Rpc_Ftp_ListDirectoryRequest.with { $0.remoteDir = remoteDir }
            let call = service.listDirectory(request)
            call.response.whenComplete { outcome in
                single(outcome.flatMap { reply in
                    Result {
                        guard reply.hasFtpResult else { throw RuntimeFtpError("Missing directory result") }
                        let result = FtpResult.translateFromRpc(reply.ftpResult)
                        guard result.result == .success else {
                            throw FtpError(code: result.result, description: result.resultStr)
                        }
                        guard reply.hasData else { throw RuntimeFtpError("Missing directory listing") }
                        return reply.data.entries.map(DirectoryEntry.init)
                    }
                })
            }
            return Disposables.create { call.cancel(promise: nil) }
        }
    }

    /**
     Creates a remote directory.

     - Parameter remoteDir: The remote directory to create.
     
     */
    public func createDirectory(remoteDir: String) -> Completable {
        return Completable.create { completable in
            var request = Mavsdk_Rpc_Ftp_CreateDirectoryRequest()

            
                
            request.remoteDir = remoteDir
                
            

            do {
                
                let response = self.service.createDirectory(request)

                let result = try response.response.wait().ftpResult
                if (result.result == Mavsdk_Rpc_Ftp_FtpResult.Result.success) {
                    completable(.completed)
                } else {
                    completable(.error(FtpError(code: FtpResult.Result.translateFromRpc(result.result), description: result.resultStr)))
                }
                
            } catch {
                completable(.error(error))
            }

            return Disposables.create()
        }
    }

    /**
     Removes a remote directory.

     - Parameter remoteDir: The remote directory to remove.
     
     */
    public func removeDirectory(remoteDir: String) -> Completable {
        return Completable.create { completable in
            var request = Mavsdk_Rpc_Ftp_RemoveDirectoryRequest()

            
                
            request.remoteDir = remoteDir
                
            

            do {
                
                let response = self.service.removeDirectory(request)

                let result = try response.response.wait().ftpResult
                if (result.result == Mavsdk_Rpc_Ftp_FtpResult.Result.success) {
                    completable(.completed)
                } else {
                    completable(.error(FtpError(code: FtpResult.Result.translateFromRpc(result.result), description: result.resultStr)))
                }
                
            } catch {
                completable(.error(error))
            }

            return Disposables.create()
        }
    }

    /**
     Removes a remote file.

     - Parameter remoteFilePath: The path of the remote file to remove.
     
     */
    public func removeFile(remoteFilePath: String) -> Completable {
        return Completable.create { completable in
            var request = Mavsdk_Rpc_Ftp_RemoveFileRequest()

            
                
            request.remoteFilePath = remoteFilePath
                
            

            do {
                
                let response = self.service.removeFile(request)

                let result = try response.response.wait().ftpResult
                if (result.result == Mavsdk_Rpc_Ftp_FtpResult.Result.success) {
                    completable(.completed)
                } else {
                    completable(.error(FtpError(code: FtpResult.Result.translateFromRpc(result.result), description: result.resultStr)))
                }
                
            } catch {
                completable(.error(error))
            }

            return Disposables.create()
        }
    }

    /**
     Renames a remote file or remote directory.

     - Parameters:
        - remoteFromPath: The remote source path.
        - remoteToPath: The remote destination path.
     
     */
    public func rename(remoteFromPath: String, remoteToPath: String) -> Completable {
        return Completable.create { completable in
            var request = Mavsdk_Rpc_Ftp_RenameRequest()

            
                
            request.remoteFromPath = remoteFromPath
                
            
                
            request.remoteToPath = remoteToPath
                
            

            do {
                
                let response = self.service.rename(request)

                let result = try response.response.wait().ftpResult
                if (result.result == Mavsdk_Rpc_Ftp_FtpResult.Result.success) {
                    completable(.completed)
                } else {
                    completable(.error(FtpError(code: FtpResult.Result.translateFromRpc(result.result), description: result.resultStr)))
                }
                
            } catch {
                completable(.error(error))
            }

            return Disposables.create()
        }
    }

    /**
     Compares a local file to a remote file using a CRC32 checksum.

     - Parameters:
        - localFilePath: The path of the local file.
        - remoteFilePath: The path of the remote file.
     
     */
    public func areFilesIdentical(localFilePath: String, remoteFilePath: String) -> Single<Bool> {
        return Single<Bool>.create { single in
            var request = Mavsdk_Rpc_Ftp_AreFilesIdenticalRequest()

            
                
            request.localFilePath = localFilePath
                
            
                
            request.remoteFilePath = remoteFilePath
                
            

            do {
                let response = self.service.areFilesIdentical(request)

                
                let result = try response.response.wait().ftpResult
                if (result.result != Mavsdk_Rpc_Ftp_FtpResult.Result.success) {
                    single(.failure(FtpError(code: FtpResult.Result.translateFromRpc(result.result), description: result.resultStr)))

                    return Disposables.create()
                }
                

    	    let areIdentical = try response.response.wait().areIdentical
                
                single(.success(areIdentical))
            } catch {
                single(.failure(error))
            }

            return Disposables.create()
        }
    }

    /**
     Set root directory for MAVLink FTP server.

     - Parameter rootDir: The root directory to set.
     
     */
    @available(*, deprecated, message: "The packaged v4 server does not expose its FTP root-directory setting.")
    public func setRootDirectory(rootDir: String) -> Completable {
        return Completable.create { completable in
            var request = Mavsdk_Rpc_Ftp_SetRootDirectoryRequest()

            
                
            request.rootDir = rootDir
                
            

            do {
                
                let response = self.service.setRootDirectory(request, callOptions: .init(timeLimit: .timeout(.seconds(15))))

                let result = try response.response.wait().ftpResult
                if (result.result == Mavsdk_Rpc_Ftp_FtpResult.Result.success) {
                    completable(.completed)
                } else {
                    completable(.error(FtpError(code: FtpResult.Result.translateFromRpc(result.result), description: result.resultStr)))
                }
                
            } catch {
                completable(.error(LegacyRPCUnavailable.map(error, api: "Ftp.setRootDirectory",
                    migration: "The packaged v4 server does not expose its FTP root-directory setting.")))
            }

            return Disposables.create()
        }
    }

    /**
     Set target component ID. By default it is the autopilot.

     - Parameter compid: The component ID to set.
     
     */
    public func setTargetCompid(compid: UInt32) -> Completable {
        return Completable.create { completable in
            var request = Mavsdk_Rpc_Ftp_SetTargetCompidRequest()

            
                
            request.compid = compid
                
            

            do {
                
                let response = self.service.setTargetCompid(request)

                let result = try response.response.wait().ftpResult
                if (result.result == Mavsdk_Rpc_Ftp_FtpResult.Result.success) {
                    completable(.completed)
                } else {
                    completable(.error(FtpError(code: FtpResult.Result.translateFromRpc(result.result), description: result.resultStr)))
                }
                
            } catch {
                completable(.error(error))
            }

            return Disposables.create()
        }
    }

    /**
     Get our own component ID.

     
     */
    @available(*, deprecated, message: "The packaged v4 server does not expose its internal FTP component ID.")
    public func getOurCompid() -> Single<UInt32> {
        return Single<UInt32>.create { single in
            let request = Mavsdk_Rpc_Ftp_GetOurCompidRequest()

            

            do {
                let response = self.service.getOurCompid(request, callOptions: .init(timeLimit: .timeout(.seconds(15))))

                

    	    let compid = try response.response.wait().compid
                
                single(.success(compid))
            } catch {
                single(.failure(LegacyRPCUnavailable.map(error, api: "Ftp.getOurCompid",
                    migration: "The packaged v4 server does not expose its internal FTP component ID.")))
            }

            return Disposables.create()
        }
    }
}