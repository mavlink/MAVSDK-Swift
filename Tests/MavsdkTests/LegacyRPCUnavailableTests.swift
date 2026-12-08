import GRPC
import NIO
import RxBlocking
import RxSwift
import XCTest
@testable import Mavsdk

private final class MissingLegacyService: CallHandlerProvider {
    let serviceName: Substring
    init(serviceName: Substring) { self.serviceName = serviceName }
    func handle(method name: Substring, context: CallHandlerContext) -> GRPCServerHandlerProtocol? {
        nil
    }
}

final class LegacyRPCUnavailableTests: XCTestCase {
    func testEveryRetiredPublicAPIReportsTheRealMissingEndpoint() throws {
        let allServices = [
            "action.ActionService", "camera.CameraService", "component_information.ComponentInformationService",
            "component_information_server.ComponentInformationServerService", "ftp.FtpService",
            "gimbal.GimbalService", "telemetry.TelemetryService"
        ].map { MissingLegacyService(serviceName: Substring("mavsdk.rpc." + $0)) }
        let group = MultiThreadedEventLoopGroup(numberOfThreads: 2)
        defer { try? group.syncShutdownGracefully() }
        let server = try Server.insecure(group: group).withServiceProviders(allServices)
            .bind(host: "127.0.0.1", port: 0).wait()
        defer { _ = try? server.close().wait() }
        let port = try XCTUnwrap(server.channel.localAddress?.port)
        let channel = ClientConnection.insecure(group: group).connect(host: "127.0.0.1", port: port)
        defer { _ = try? channel.close().wait() }
        let q = ConcurrentDispatchQueueScheduler(qos: .default)
        let action = Action(service: .init(channel: channel), scheduler: q, eventLoopGroup: group)
        let camera = Camera(service: .init(channel: channel), scheduler: q, eventLoopGroup: group)
        let info = ComponentInformation(service: .init(channel: channel), scheduler: q, eventLoopGroup: group)
        let provider = ComponentInformationServer(service: .init(channel: channel), scheduler: q, eventLoopGroup: group)
        let ftp = Ftp(service: .init(channel: channel), scheduler: q, eventLoopGroup: group)
        let gimbal = Gimbal(service: .init(channel: channel), scheduler: q, eventLoopGroup: group)
        let telemetry = Telemetry(service: .init(channel: channel), scheduler: q, eventLoopGroup: group)
        let parameter = ComponentInformationServer.FloatParam(name: "fixture", shortDescription: "",
            longDescription: "", unit: "", decimalPlaces: 1, startValue: 1, defaultValue: 1, minValue: 0, maxValue: 2)
        // All routes below terminate in this inert, synthetic server. No device or hardware is used.
        let checks: [(String, Observable<Void>)] = [
            ("Action.getMaximumSpeed", action.getMaximumSpeed().asObservable().map { _ in () }),
            ("Action.setMaximumSpeed", action.setMaximumSpeed(speed: 3).asObservable().map { _ in () }),
            ("Camera.prepare", camera.prepare().asObservable().map { _ in () }),
            ("ComponentInformation.accessFloatParams", info.accessFloatParams().asObservable().map { _ in () }),
            ("ComponentInformation.floatParam", info.floatParam.map { _ in () }),
            ("ComponentInformationServer.provideFloatParam", provider.provideFloatParam(param: parameter).asObservable().map { _ in () }),
            ("ComponentInformationServer.floatParam", provider.floatParam.map { _ in () }),
            ("Ftp.getOurCompid", ftp.getOurCompid().asObservable().map { _ in () }),
            ("Ftp.reset", ftp.reset().asObservable().map { _ in () }),
            ("Ftp.setRootDirectory", ftp.setRootDirectory(rootDir: "fixture").asObservable().map { _ in () }),
            ("Gimbal.setMode", gimbal.setMode(gimbalMode: .yawFollow).asObservable().map { _ in () }),
            ("Gimbal.setPitchAndYaw", gimbal.setPitchAndYaw(pitchDeg: 0, yawDeg: 0).asObservable().map { _ in () }),
            ("Gimbal.setPitchRateAndYawRate", gimbal.setPitchRateAndYawRate(pitchRateDegS: 0, yawRateDegS: 0).asObservable().map { _ in () }),
            ("Telemetry.setRateCameraAttitude", telemetry.setRateCameraAttitude(rateHz: 3).asObservable().map { _ in () }),
            ("Telemetry.cameraAttitudeEuler", telemetry.cameraAttitudeEuler.map { _ in () }),
            ("Telemetry.cameraAttitudeQuaternion", telemetry.cameraAttitudeQuaternion.map { _ in () })
        ]
        for (api, stream) in checks {
            XCTAssertThrowsError(try stream.toBlocking(timeout: 3).toArray(), api) { err in
                XCTAssertEqual((err as? LegacyRPCUnavailable)?.api, api)
                XCTAssertFalse((err as? LegacyRPCUnavailable)?.migration.isEmpty ?? true)
                XCTAssertTrue(err.localizedDescription.contains(api))
            }
        }
    }

    func testIncompatibleWireMethodsRefuseBeforeMakingAnyCall() throws {
        let group = MultiThreadedEventLoopGroup(numberOfThreads: 1)
        defer { try? group.syncShutdownGracefully() }
        let channel = ClientConnection.insecure(group: group).connect(host: "127.0.0.1", port: 1)
        defer { _ = try? channel.close().wait() }
        let q = ConcurrentDispatchQueueScheduler(qos: .default)
        let gimbal = Gimbal(service: .init(channel: channel), scheduler: q, eventLoopGroup: group)
        let shell = Shell(service: .init(channel: channel), scheduler: q, eventLoopGroup: group)

        XCTAssertThrowsError(try gimbal.setRoiLocation(latitudeDeg: 0, longitudeDeg: 0, altitudeM: 0)
            .asObservable().toBlocking(timeout: 1).toArray()) {
            XCTAssertEqual(($0 as? IncompatibleV4WireAPI)?.api, "Gimbal.setRoiLocation")
        }
        XCTAssertThrowsError(try shell.send(command: "").asObservable().toBlocking(timeout: 1).toArray()) {
            XCTAssertEqual(($0 as? IncompatibleV4WireAPI)?.api, "Shell.send")
        }
        XCTAssertThrowsError(try shell.receive.toBlocking(timeout: 1).toArray()) {
            XCTAssertEqual(($0 as? IncompatibleV4WireAPI)?.api, "Shell.receive")
        }
        // In v4, ID zero would mean all gimbals; never choose it implicitly.
        XCTAssertThrowsError(try gimbal.takeControl(gimbalID: 0, controlMode: .primary)
            .asObservable().toBlocking(timeout: 1).toArray()) {
            XCTAssertNotNil($0 as? Gimbal.RuntimeGimbalError)
        }
        XCTAssertThrowsError(try gimbal.releaseControl(gimbalID: 0)
            .asObservable().toBlocking(timeout: 1).toArray()) {
            XCTAssertNotNil($0 as? Gimbal.RuntimeGimbalError)
        }
    }

    func testOtherServerStatusesAreNotMisclassifiedAsRetiredRPCs() {
        for code: GRPCStatus.Code in [.deadlineExceeded, .unavailable, .permissionDenied] {
            let status = GRPCStatus(code: code, message: "fixture")
            let result = LegacyRPCUnavailable.map(status, api: "fixture", migration: "fixture")
            XCTAssertEqual((result as? GRPCStatus)?.code, code)
        }
    }
}
