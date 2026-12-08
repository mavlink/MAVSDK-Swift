import GRPC
import NIO
import RxSwift

/// Read component metadata using the MAVSDK 4.3.0 service.
public final class ComponentMetadata {
    private let service: Mavsdk_Rpc_ComponentMetadata_ComponentMetadataServiceNIOClient
    private let scheduler: SchedulerType
    private let group: EventLoopGroup
    private let channel: ClientConnection
    private let ownsConnection: Bool

    public convenience init(
        address: String = "localhost",
        port: Int32 = 50051,
        scheduler: SchedulerType = ConcurrentDispatchQueueScheduler(qos: .background)
    ) {
        let group = MultiThreadedEventLoopGroup(numberOfThreads: 1)
        let channel = ClientConnection.insecure(group: group).connect(host: address, port: Int(port))
        self.init(channel: channel, scheduler: scheduler, group: group, ownsConnection: true)
    }

    init(channel: ClientConnection, scheduler: SchedulerType, group: EventLoopGroup, ownsConnection: Bool = false) {
        self.channel = channel
        self.scheduler = scheduler
        self.group = group
        self.ownsConnection = ownsConnection
        service = Mavsdk_Rpc_ComponentMetadata_ComponentMetadataServiceNIOClient(channel: channel)
    }

    deinit {
        if ownsConnection {
            let group = group
            channel.close().whenComplete { _ in group.shutdownGracefully { _ in } }
        }
    }

    /// Non-exhaustive metadata type, retaining the numeric value of future types.
    public struct Kind: RawRepresentable, Hashable {
        public let rawValue: Int
        public init(rawValue: Int) { self.rawValue = rawValue }
        public static let allCompleted = Self(rawValue: 0)
        public static let parameters = Self(rawValue: 1)
        public static let events = Self(rawValue: 2)
    }

    public struct Update: Equatable {
        public let componentID: UInt32
        public let kind: Kind
        public let json: String
    }

    public enum MetadataError: Error, Equatable {
        case missingResult
        case missingPayload
        /// Uses the original result value so unknown statuses do not lose information.
        case serverResult(code: Int, description: String)
    }

    /// Read currently available metadata without changing the connected system.
    public func getMetadata(componentID: UInt32, kind: Kind) -> Single<String> {
        Single.create { single in
            let request = Mavsdk_Rpc_ComponentMetadata_GetMetadataRequest.with {
                $0.compid = componentID
                $0.metadataType = .init(rawValue: kind.rawValue) ?? .allCompleted
            }
            let call = self.service.getMetadata(request)
            call.response.whenComplete { outcome in
                single(outcome.flatMap { reply in
                    Result {
                        guard reply.hasComponentMetadataResult else { throw MetadataError.missingResult }
                        let result = reply.componentMetadataResult
                        guard result.result == .success else {
                            throw MetadataError.serverResult(code: result.result.rawValue, description: result.resultStr)
                        }
                        guard reply.hasResponse else { throw MetadataError.missingPayload }
                        return reply.response.jsonMetadata
                    }
                })
            }
            return Disposables.create { call.cancel(promise: nil) }
        }
    }

    /// Stream metadata availability notices. The all-completed notice may contain empty JSON.
    public func metadataAvailable() -> Observable<Update> {
        Observable<Update>.create { observer in
            // Response and status handlers share the gRPC call's event loop.
            var malformed = false
            let call = self.service.subscribeMetadataAvailable(.init()) { reply in
                guard !malformed else { return }
                guard reply.hasData else {
                    malformed = true
                    observer.onError(MetadataError.missingPayload)
                    return
                }
                observer.onNext(Update(componentID: reply.data.compid,
                                       kind: Kind(rawValue: reply.data.type.rawValue),
                                       json: reply.data.jsonMetadata))
            }
            call.status.whenComplete { result in
                guard !malformed else { return }
                switch result {
                case .success(let status) where status.code == .ok: observer.onCompleted()
                case .success(let status): observer.onError(status)
                case .failure(let error): observer.onError(error)
                }
            }
            return Disposables.create { call.cancel(promise: nil) }
        }.observe(on: scheduler)
    }
}
