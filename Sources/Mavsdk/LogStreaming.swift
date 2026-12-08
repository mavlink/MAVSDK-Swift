import Foundation
import GRPC
import NIO
import RxSwift

/// Observes bytes from an existing log stream, without starting or stopping logging.
public final class LogStreaming {
    public enum StreamError: Error, Equatable {
        case missingPayload
        case invalidBase64
    }

    private let service: Mavsdk_Rpc_LogStreaming_LogStreamingServiceNIOClient
    private let channel: ClientConnection
    private let scheduler: SchedulerType
    private let ownedGroup: EventLoopGroup?

    public convenience init(
        address: String = "localhost",
        port: Int32 = 50051,
        scheduler: SchedulerType = ConcurrentDispatchQueueScheduler(qos: .background)
    ) {
        let group = MultiThreadedEventLoopGroup(numberOfThreads: 1)
        let channel = ClientConnection.insecure(group: group).connect(host: address, port: Int(port))
        self.init(channel: channel, scheduler: scheduler, ownedGroup: group)
    }

    init(channel: ClientConnection, scheduler: SchedulerType, ownedGroup: EventLoopGroup? = nil) {
        self.channel = channel
        self.scheduler = scheduler
        self.ownedGroup = ownedGroup
        self.service = Mavsdk_Rpc_LogStreaming_LogStreamingServiceNIOClient(channel: channel)
    }

    deinit {
        if let ownedGroup {
            channel.close().whenComplete { _ in ownedGroup.shutdownGracefully { _ in } }
        }
    }

    /// Each subscription observes its own stream. Payload bytes are delivered
    /// in server order; an explicitly empty chunk is not a missing message.
    public func chunks() -> Observable<Data> {
        Observable<Data>.create { observer in
            // Response and status callbacks for one RPC use the same event loop.
            var malformed = false
            let call = self.service.subscribeLogStreamingRaw(.init()) { reply in
                guard !malformed else { return }
                let bytes: Result<Data, StreamError>
                if !reply.hasLoggingRaw {
                    bytes = .failure(.missingPayload)
                } else if let data = Data(base64Encoded: reply.loggingRaw.dataBase64) {
                    bytes = .success(data)
                } else {
                    bytes = .failure(.invalidBase64)
                }
                switch bytes {
                case .success(let data): observer.onNext(data)
                case .failure(let error):
                    malformed = true
                    observer.onError(error)
                }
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
