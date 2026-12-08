import GRPC
import RxSwift

enum TelemetryProbeError: Error, Equatable {
    case missingPosition
    case missingAttitude
    case invalidPosition
    case invalidAttitude
}

struct TelemetryProbe {
    typealias Client = Mavsdk_Rpc_Telemetry_TelemetryServiceNIOClient
    typealias Position = Mavsdk_Rpc_Telemetry_Position
    typealias Attitude = Mavsdk_Rpc_Telemetry_EulerAngle

    let service: Client
    private let scheduler = SerialDispatchQueueScheduler(qos: .default)

    func positions() -> Observable<Position> {
        receive(start: { callback in
            service.subscribePosition(.init(), handler: callback)
        }) { response in
            guard response.hasPosition else { throw TelemetryProbeError.missingPosition }
            let position = response.position
            guard (-90...90).contains(position.latitudeDeg),
                  (-180...180).contains(position.longitudeDeg),
                  position.absoluteAltitudeM.isFinite, position.relativeAltitudeM.isFinite
            else { throw TelemetryProbeError.invalidPosition }
            return position
        }
    }

    func attitudes() -> Observable<Attitude> {
        receive(start: { callback in
            service.subscribeAttitudeEuler(.init(), handler: callback)
        }) { response in
            guard response.hasAttitudeEuler else { throw TelemetryProbeError.missingAttitude }
            let attitude = response.attitudeEuler
            guard attitude.rollDeg.isFinite, attitude.pitchDeg.isFinite, attitude.yawDeg.isFinite
            else { throw TelemetryProbeError.invalidAttitude }
            return attitude
        }
    }

    private func receive<Request, Response, Value>(
        start: @escaping (@escaping (Response) -> Void) -> ServerStreamingCall<Request, Response>,
        decode: @escaping (Response) throws -> Value
    ) -> Observable<Value> {
        Observable<Response>.create { observer in
            let call = start { observer.onNext($0) }
            call.status.whenComplete { result in
                switch result {
                case .success(let status) where status.code == .ok: observer.onCompleted()
                case .success(let status): observer.onError(status)
                case .failure(let error): observer.onError(error)
                }
            }
            return Disposables.create { call.cancel(promise: nil) }
        }
        .observe(on: scheduler)
        .map(decode)
    }
}
