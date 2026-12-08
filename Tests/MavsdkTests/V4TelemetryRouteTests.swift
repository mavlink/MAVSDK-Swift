import GRPC
import NIO
import RxBlocking
import RxSwift
import XCTest
@testable import Mavsdk

final class V4TelemetryRouteTests: XCTestCase {
    private func withFixture<T>(_ configure: (GeneratedTelemetryIndexFixture) -> Void,
                                _ run: (Telemetry) throws -> T) throws -> T {
        let fixture = GeneratedTelemetryIndexFixture()
        configure(fixture)
        let group = MultiThreadedEventLoopGroup(numberOfThreads: 2)
        defer { try? group.syncShutdownGracefully() }
        let server = try Server.insecure(group: group).withServiceProviders([fixture])
            .bind(host: "127.0.0.1", port: 0).wait()
        defer { _ = try? server.close().wait() }
        let channel = ClientConnection.insecure(group: group)
            .connect(host: "127.0.0.1", port: try XCTUnwrap(server.channel.localAddress?.port))
        defer { _ = try? channel.close().wait() }
        let service = Mavsdk_Rpc_Telemetry_TelemetryServiceClient(channel: channel)
        let client = Telemetry(service: service, scheduler: ConcurrentDispatchQueueScheduler(qos: .default),
                               eventLoopGroup: group)
        return try run(client)
    }

    func testRemovedLegacyCameraOrientationRoutesTerminateWithCompatibilityError() throws {
        try withFixture({ _ in }) { client in
            XCTAssertThrowsError(try client.cameraAttitudeEuler.toBlocking(timeout: 2).toArray()) {
                XCTAssertEqual(($0 as? LegacyRPCUnavailable)?.api, "Telemetry.cameraAttitudeEuler")
            }
            XCTAssertThrowsError(try client.cameraAttitudeQuaternion.toBlocking(timeout: 2).toArray()) {
                XCTAssertEqual(($0 as? LegacyRPCUnavailable)?.api, "Telemetry.cameraAttitudeQuaternion")
            }
        }
    }

    func testPositionUsesItsOwnRouteAndPreservesValues() throws {
        let values = try withFixture({
            $0.subscribePositionReplies = [.with { $0.position.latitudeDeg = 12.5 }]
        }) { try $0.position.toBlocking(timeout: 3).toArray() }
        XCTAssertEqual(values.map(\.latitudeDeg), [12.5])
    }

    func testPositionDoesNotInventAMissingReading() throws {
        try withFixture({ $0.subscribePositionReplies = [.init()] }) { client in
            XCTAssertThrowsError(try client.position.toBlocking(timeout: 3).toArray()) {
                XCTAssertEqual(($0 as? Telemetry.RuntimeTelemetryError)?.description, "Missing position payload")
            }
        }
    }

    func testAttitudeQuaternionUsesItsOwnRouteAndPreservesValues() throws {
        let values = try withFixture({
            $0.subscribeAttitudeQuaternionReplies = [.with { $0.attitudeQuaternion.timestampUs = UInt64.max }]
        }) { try $0.attitudeQuaternion.toBlocking(timeout: 3).toArray() }
        XCTAssertEqual(values.map(\.timestampUs), [UInt64.max])
    }

    func testAttitudeQuaternionDoesNotInventAMissingReading() throws {
        try withFixture({ $0.subscribeAttitudeQuaternionReplies = [.init()] }) { client in
            XCTAssertThrowsError(try client.attitudeQuaternion.toBlocking(timeout: 3).toArray()) {
                XCTAssertEqual(($0 as? Telemetry.RuntimeTelemetryError)?.description, "Missing attitudeQuaternion payload")
            }
        }
    }

    func testAttitudeEulerUsesItsOwnRouteAndPreservesValues() throws {
        let values = try withFixture({
            $0.subscribeAttitudeEulerReplies = [.with { $0.attitudeEuler.yawDeg = 17.25 }]
        }) { try $0.attitudeEuler.toBlocking(timeout: 3).toArray() }
        XCTAssertEqual(values.map(\.yawDeg), [17.25])
    }

    func testAttitudeEulerDoesNotInventAMissingReading() throws {
        try withFixture({ $0.subscribeAttitudeEulerReplies = [.init()] }) { client in
            XCTAssertThrowsError(try client.attitudeEuler.toBlocking(timeout: 3).toArray()) {
                XCTAssertEqual(($0 as? Telemetry.RuntimeTelemetryError)?.description, "Missing attitudeEuler payload")
            }
        }
    }

    func testAttitudeAngularVelocityBodyUsesItsOwnRouteAndPreservesValues() throws {
        let values = try withFixture({
            $0.subscribeAttitudeAngularVelocityBodyReplies = [.with { $0.attitudeAngularVelocityBody.rollRadS = -1.25 }]
        }) { try $0.attitudeAngularVelocityBody.toBlocking(timeout: 3).toArray() }
        XCTAssertEqual(values.map(\.rollRadS), [-1.25])
    }

    func testAttitudeAngularVelocityBodyDoesNotInventAMissingReading() throws {
        try withFixture({ $0.subscribeAttitudeAngularVelocityBodyReplies = [.init()] }) { client in
            XCTAssertThrowsError(try client.attitudeAngularVelocityBody.toBlocking(timeout: 3).toArray()) {
                XCTAssertEqual(($0 as? Telemetry.RuntimeTelemetryError)?.description, "Missing attitudeAngularVelocityBody payload")
            }
        }
    }

    func testGpsInfoUsesItsOwnRouteAndPreservesValues() throws {
        let values = try withFixture({
            $0.subscribeGpsInfoReplies = [.with { $0.gpsInfo.numSatellites = 19 }]
        }) { try $0.gpsInfo.toBlocking(timeout: 3).toArray() }
        XCTAssertEqual(values.map(\.numSatellites), [19])
    }

    func testGpsInfoDoesNotInventAMissingReading() throws {
        try withFixture({ $0.subscribeGpsInfoReplies = [.init()] }) { client in
            XCTAssertThrowsError(try client.gpsInfo.toBlocking(timeout: 3).toArray()) {
                XCTAssertEqual(($0 as? Telemetry.RuntimeTelemetryError)?.description, "Missing gpsInfo payload")
            }
        }
    }

    func testHeadingUsesItsOwnRouteAndPreservesValues() throws {
        let values = try withFixture({
            $0.subscribeHeadingReplies = [.with { $0.headingDeg.headingDeg = 257.25 }]
        }) { try $0.heading.toBlocking(timeout: 3).toArray() }
        XCTAssertEqual(values.map(\.headingDeg), [257.25])
    }

    func testHeadingDoesNotInventAMissingReading() throws {
        try withFixture({ $0.subscribeHeadingReplies = [.init()] }) { client in
            XCTAssertThrowsError(try client.heading.toBlocking(timeout: 3).toArray()) {
                XCTAssertEqual(($0 as? Telemetry.RuntimeTelemetryError)?.description, "Missing headingDeg payload")
            }
        }
    }

    func testImuUsesItsOwnRouteAndPreservesValues() throws {
        let values = try withFixture({
            $0.subscribeImuReplies = [.with { $0.imu.temperatureDegc = 36.25 }]
        }) { try $0.imu.toBlocking(timeout: 3).toArray() }
        XCTAssertEqual(values.map(\.temperatureDegc), [36.25])
    }

    func testImuDoesNotInventAMissingReading() throws {
        try withFixture({ $0.subscribeImuReplies = [.init()] }) { client in
            XCTAssertThrowsError(try client.imu.toBlocking(timeout: 3).toArray()) {
                XCTAssertEqual(($0 as? Telemetry.RuntimeTelemetryError)?.description, "Missing imu payload")
            }
        }
    }

    func testScaledImuUsesItsOwnRouteAndPreservesValues() throws {
        let values = try withFixture({
            $0.subscribeScaledImuReplies = [.with { $0.imu.temperatureDegc = 27.75 }]
        }) { try $0.scaledImu.toBlocking(timeout: 3).toArray() }
        XCTAssertEqual(values.map(\.temperatureDegc), [27.75])
    }

    func testScaledImuDoesNotInventAMissingReading() throws {
        try withFixture({ $0.subscribeScaledImuReplies = [.init()] }) { client in
            XCTAssertThrowsError(try client.scaledImu.toBlocking(timeout: 3).toArray()) {
                XCTAssertEqual(($0 as? Telemetry.RuntimeTelemetryError)?.description, "Missing imu payload")
            }
        }
    }

    func testRawImuUsesItsOwnRouteAndPreservesValues() throws {
        let values = try withFixture({
            $0.subscribeRawImuReplies = [.with { $0.imu.timestampUs = UInt64.max - 1 }]
        }) { try $0.rawImu.toBlocking(timeout: 3).toArray() }
        XCTAssertEqual(values.map(\.timestampUs), [UInt64.max - 1])
    }

    func testRawImuDoesNotInventAMissingReading() throws {
        try withFixture({ $0.subscribeRawImuReplies = [.init()] }) { client in
            XCTAssertThrowsError(try client.rawImu.toBlocking(timeout: 3).toArray()) {
                XCTAssertEqual(($0 as? Telemetry.RuntimeTelemetryError)?.description, "Missing imu payload")
            }
        }
    }

    func testRcStatusUsesItsOwnRouteAndPreservesValues() throws {
        let values = try withFixture({
            $0.subscribeRcStatusReplies = [.with { $0.rcStatus.signalStrengthPercent = 83.75 }]
        }) { try $0.rcStatus.toBlocking(timeout: 3).toArray() }
        XCTAssertEqual(values.map(\.signalStrengthPercent), [83.75])
    }

    func testRcStatusDoesNotInventAMissingReading() throws {
        try withFixture({ $0.subscribeRcStatusReplies = [.init()] }) { client in
            XCTAssertThrowsError(try client.rcStatus.toBlocking(timeout: 3).toArray()) {
                XCTAssertEqual(($0 as? Telemetry.RuntimeTelemetryError)?.description, "Missing rcStatus payload")
            }
        }
    }

    func testVelocityNedUsesItsOwnRouteAndPreservesValues() throws {
        let values = try withFixture({
            $0.subscribeVelocityNedReplies = [.with { $0.velocityNed.northMS = -3.5 }]
        }) { try $0.velocityNed.toBlocking(timeout: 3).toArray() }
        XCTAssertEqual(values.map(\.northMS), [-3.5])
    }

    func testVelocityNedDoesNotInventAMissingReading() throws {
        try withFixture({ $0.subscribeVelocityNedReplies = [.init()] }) { client in
            XCTAssertThrowsError(try client.velocityNed.toBlocking(timeout: 3).toArray()) {
                XCTAssertEqual(($0 as? Telemetry.RuntimeTelemetryError)?.description, "Missing velocityNed payload")
            }
        }
    }

    func testHealthAllOkRetainsExplicitFalseAndCompletes() throws {
        let values = try withFixture({
            $0.subscribeHealthAllOkReplies = [.init(), .with { $0.isHealthAllOk = true }]
        }) { try $0.healthAllOk.toBlocking(timeout: 3).toArray() }
        XCTAssertEqual(values, [false, true])
    }

    func testHeadingRetainsTransportFailureAfterSendingAReading() throws {
        try withFixture({
            $0.subscribeHeadingReplies = [.with { $0.headingDeg.headingDeg = 14 }]
            $0.terminalStatus = .init(code: .unavailable)
        }) { client in
            XCTAssertThrowsError(try client.heading.toBlocking(timeout: 3).toArray()) {
                XCTAssertEqual(($0 as? GRPCStatus)?.code, .unavailable)
            }
        }
    }
}

extension V4TelemetryRouteTests {
    func testV4SensorOrientationKeepsAbsentAndExplicitDefaultsDistinct() throws {
        let real = Mavsdk_Rpc_Telemetry_DistanceSensorResponse.with {
            $0.distanceSensor.minimumDistanceM = 0.5
            $0.distanceSensor.maximumDistanceM = 16
            $0.distanceSensor.currentDistanceM = 3.25
            $0.distanceSensor.orientation = .with {
                $0.rollDeg = -12.5; $0.pitchDeg = 6.25; $0.yawDeg = 91; $0.timestampUs = .max
            }
        }
        let legacy = Mavsdk_Rpc_Telemetry_DistanceSensorResponse.with {
            $0.distanceSensor = .with {
                $0.minimumDistanceM = 0.5; $0.maximumDistanceM = 16; $0.currentDistanceM = 3.25
            }
        }
        var explicit = legacy
        explicit.distanceSensor.orientation = .init()
        let values = try withFixture({ $0.subscribeDistanceSensorReplies = [real, legacy, explicit] }) {
            try $0.distanceSensor.toBlocking(timeout: 3).toArray()
        }
        XCTAssertEqual(values.map(\.currentDistanceM), [3.25, 3.25, 3.25])
        let orientation = try XCTUnwrap(values.first?.orientation)
        XCTAssertEqual(orientation.rollDeg, -12.5)
        XCTAssertEqual(orientation.pitchDeg, 6.25)
        XCTAssertEqual(orientation.yawDeg, 91)
        XCTAssertEqual(orientation.timestampUs, .max)
        XCTAssertNil(values[1].orientation)
        XCTAssertEqual(values[2].orientation?.timestampUs, 0)
        XCTAssertNotEqual(values[1], values[2])
        XCTAssertEqual(values.map(\.rpcDistanceSensor), [real, legacy, explicit].map(\.distanceSensor))
        XCTAssertEqual(Telemetry.DistanceSensor(minimumDistanceM: 0.5, maximumDistanceM: 16, currentDistanceM: 3.25), values[1])
    }

    func testV4GroundTruthRetainsFullTimestampAndLegacyZeroDefault() throws {
        let simulated = Mavsdk_Rpc_Telemetry_GroundTruthResponse.with {
            $0.groundTruth.latitudeDeg = -12.25
            $0.groundTruth.longitudeDeg = 43.75
            $0.groundTruth.absoluteAltitudeM = 4.5
            $0.groundTruth.timestampUs = .max
        }
        var legacy = simulated
        legacy.groundTruth.timestampUs = 0
        let values = try withFixture({ $0.subscribeGroundTruthReplies = [simulated, legacy] }) {
            try $0.groundTruth.toBlocking(timeout: 3).toArray()
        }
        XCTAssertEqual(values.map(\.timestampUs), [.max, 0])
        XCTAssertEqual(values.map(\.latitudeDeg), [-12.25, -12.25])
        XCTAssertEqual(values.map(\.longitudeDeg), [43.75, 43.75])
        XCTAssertEqual(values.map(\.absoluteAltitudeM), [4.5, 4.5])
        XCTAssertNotEqual(values[0], values[1])
        XCTAssertEqual(values.map(\.rpcGroundTruth), [simulated.groundTruth, legacy.groundTruth])
        XCTAssertEqual(Telemetry.GroundTruth(latitudeDeg: -12.25, longitudeDeg: 43.75, absoluteAltitudeM: 4.5), values[1])
    }

    func testV4DistanceSensorMissingPayloadFailsRatherThanInventingSample() throws {
        try withFixture({ $0.subscribeDistanceSensorReplies = [.init()] }) {
            XCTAssertThrowsError(try $0.distanceSensor.toBlocking(timeout: 3).toArray()) {
                XCTAssertEqual(($0 as? Telemetry.RuntimeTelemetryError)?.description, "Missing distanceSensor payload")
            }
        }
    }

    func testV4GroundTruthMissingPayloadFailsRatherThanInventingSample() throws {
        try withFixture({ $0.subscribeGroundTruthReplies = [.init()] }) {
            XCTAssertThrowsError(try $0.groundTruth.toBlocking(timeout: 3).toArray()) {
                XCTAssertEqual(($0 as? Telemetry.RuntimeTelemetryError)?.description, "Missing groundTruth payload")
            }
        }
    }
}

extension V4TelemetryRouteTests {
    func testBooleanObservationRoutesKeepExplicitFalseAndComplete() throws {
        try withFixture({
            $0.subscribeInAirReplies = [.init(), .with { $0.isInAir = true }]
            $0.subscribeArmedReplies = [.with { $0.isArmed = true }, .init()]
        }) {
            XCTAssertEqual(try $0.inAir.toBlocking(timeout: 3).toArray(), [false, true])
            XCTAssertEqual(try $0.armed.toBlocking(timeout: 3).toArray(), [true, false])
        }
    }

    func testLandedObservationsPreserveAllKnownAndFutureValues() throws {
        let expected: [Telemetry.LandedState] = [.unknown, .onGround, .inAir, .takingOff, .landing, .UNRECOGNIZED(93)]
        let received = try withFixture({
            $0.subscribeLandedStateReplies = [0, 1, 2, 3, 4, 93].map { raw in
                .with { $0.landedState = .init(rawValue: raw)! }
            }
        }) { try $0.landedState.toBlocking(timeout: 3).toArray() }
        XCTAssertEqual(received, expected)
        XCTAssertEqual(received.map { $0.rpcLandedState.rawValue }, [0, 1, 2, 3, 4, 93])
    }

    func testVtolObservationsPreserveAllKnownAndFutureValues() throws {
        let expected: [Telemetry.VtolState] = [.undefined, .transitionToFw, .transitionToMc, .mc, .fw, .UNRECOGNIZED(93)]
        let received = try withFixture({
            $0.subscribeVtolStateReplies = [0, 1, 2, 3, 4, 93].map { raw in
                .with { $0.vtolState = .init(rawValue: raw)! }
            }
        }) { try $0.vtolState.toBlocking(timeout: 3).toArray() }
        XCTAssertEqual(received, expected)
        XCTAssertEqual(received.map { $0.rpcVtolState.rawValue }, [0, 1, 2, 3, 4, 93])
    }

    func testFixedwingMeasurementsKeepV4FieldsAndLegacyDefaults() throws {
        let wire = Mavsdk_Rpc_Telemetry_FixedwingMetrics.with {
            $0.airspeedMS = 13.75; $0.throttlePercentage = 47; $0.climbRateMS = -0.25
            $0.groundspeedMS = 10.5; $0.headingDeg = 334.5; $0.absoluteAltitudeM = 14.25
        }
        let observed = try withFixture({
            $0.subscribeFixedwingMetricsReplies = [.with { $0.fixedwingMetrics = wire }]
        }) { try $0.fixedwingMetrics.toBlocking(timeout: 3).single() }
        XCTAssertEqual(observed, .init(airspeedMS: 13.75, throttlePercentage: 47, climbRateMS: -0.25,
                                      groundspeedMS: 10.5, headingDeg: 334.5, absoluteAltitudeM: 14.25))
        XCTAssertEqual(observed.rpcFixedwingMetrics, wire)
        let legacy = Telemetry.FixedwingMetrics(airspeedMS: 13.75, throttlePercentage: 47, climbRateMS: -0.25)
        XCTAssertNotEqual(legacy, observed)
        XCTAssertEqual(legacy.groundspeedMS, 0)
        XCTAssertEqual(legacy.headingDeg, 0)
        XCTAssertEqual(legacy.absoluteAltitudeM, 0)
    }

    func testRawGpsFixtureRoundTripsUncertaintiesAndFullWidthTime() throws {
        let wire = Mavsdk_Rpc_Telemetry_RawGps.with {
            $0.timestampUs = 9_007_199_254_740_997
            $0.latitudeDeg = -1.75; $0.longitudeDeg = 14.125; $0.absoluteAltitudeM = 111.5
            $0.hdop = 0.5; $0.vdop = 1.5; $0.velocityMS = 2.25; $0.cogDeg = 20.75
            $0.altitudeEllipsoidM = 120.75; $0.horizontalUncertaintyM = 3.125
            $0.verticalUncertaintyM = 4.25; $0.velocityUncertaintyMS = 0.375
            $0.headingUncertaintyDeg = 2.5; $0.yawDeg = 21.5
        }
        let observed = try withFixture({
            $0.subscribeRawGpsReplies = [.with { $0.rawGps = wire }]
        }) { try $0.rawGps.toBlocking(timeout: 3).single() }
        XCTAssertEqual(observed, .init(timestampUs: 9_007_199_254_740_997, latitudeDeg: -1.75, longitudeDeg: 14.125,
                                      absoluteAltitudeM: 111.5, hdop: 0.5, vdop: 1.5, velocityMS: 2.25,
                                      cogDeg: 20.75, altitudeEllipsoidM: 120.75, horizontalUncertaintyM: 3.125,
                                      verticalUncertaintyM: 4.25, velocityUncertaintyMS: 0.375,
                                      headingUncertaintyDeg: 2.5, yawDeg: 21.5))
        XCTAssertEqual(observed.rpcRawGps, wire)
    }

    func testDiagnosticStreamsDistinguishMissingReadingFromExplicitDefault() throws {
        try withFixture({
            $0.subscribeFixedwingMetricsReplies = [.init()]
            $0.subscribeRawGpsReplies = [.init()]
        }) {
            XCTAssertThrowsError(try $0.fixedwingMetrics.toBlocking(timeout: 3).single()) {
                XCTAssertEqual(($0 as? Telemetry.RuntimeTelemetryError)?.description, "Missing fixedwingMetrics payload")
            }
            XCTAssertThrowsError(try $0.rawGps.toBlocking(timeout: 3).single()) {
                XCTAssertEqual(($0 as? Telemetry.RuntimeTelemetryError)?.description, "Missing rawGps payload")
            }
        }
        try withFixture({
            $0.subscribeFixedwingMetricsReplies = [.with { $0.fixedwingMetrics = .init() }]
            $0.subscribeRawGpsReplies = [.with { $0.rawGps = .init() }]
        }) {
            XCTAssertEqual(try $0.fixedwingMetrics.toBlocking(timeout: 3).single().rpcFixedwingMetrics, .init())
            XCTAssertEqual(try $0.rawGps.toBlocking(timeout: 3).single().rpcRawGps, .init())
        }
    }
}

extension V4TelemetryRouteTests {
    func testSyntheticOdometryRetainsNestedMeasurementsAndCovarianceOrdering() throws {
        let expected = Telemetry.Odometry(
            timeUsec: 9_007_199_254_741_003, frameID: .visionNed, childFrameID: .estimNed,
            positionBody: .init(xM: -1.5, yM: 2.25, zM: 3.125),
            q: .init(w: 1, x: 0, y: 0, z: 0, timestampUs: 17),
            velocityBody: .init(xMS: -0.125, yMS: 0.25, zMS: 0.5),
            angularVelocityBody: .init(rollRadS: 0.375, pitchRadS: -0.625, yawRadS: 0.875),
            poseCovariance: .init(covarianceMatrix: (0..<21).map { Float($0) / 8 }),
            velocityCovariance: .init(covarianceMatrix: (0..<21).map { -Float($0) / 16 }))
        // Compare the captured values to independently named fields rather than a Swift wrapper round-trip alone.
        let wire = Mavsdk_Rpc_Telemetry_Odometry.with {
            $0.timeUsec = 9_007_199_254_741_003
            $0.frameID = .visionNed; $0.childFrameID = .estimNed
            $0.positionBody.xM = -1.5; $0.positionBody.yM = 2.25; $0.positionBody.zM = 3.125
            $0.q.w = 1; $0.q.timestampUs = 17
            $0.velocityBody.xMS = -0.125; $0.velocityBody.yMS = 0.25; $0.velocityBody.zMS = 0.5
            $0.angularVelocityBody.rollRadS = 0.375
            $0.angularVelocityBody.pitchRadS = -0.625
            $0.angularVelocityBody.yawRadS = 0.875
            $0.poseCovariance.covarianceMatrix = (0..<21).map { Float($0) * 0.125 }
            $0.velocityCovariance.covarianceMatrix = (0..<21).map { Float($0) * -0.0625 }
        }
        let observed = try withFixture({
            $0.subscribeOdometryReplies = [.with { $0.odometry = wire }]
        }) { try $0.odometry.toBlocking(timeout: 3).single() }
        XCTAssertEqual(observed, expected)
        XCTAssertEqual(observed.rpcOdometry, wire)
    }

    func testSyntheticOdometryPreservesFutureFrameAndUnknownCovariance() throws {
        let wire = Mavsdk_Rpc_Telemetry_Odometry.with {
            $0.frameID = .UNRECOGNIZED(77)
            $0.childFrameID = .bodyNed
            $0.poseCovariance.covarianceMatrix = [.nan]
            $0.velocityCovariance = .init()
        }
        let observed = try withFixture({
            $0.subscribeOdometryReplies = [.with { $0.odometry = wire }]
        }) { try $0.odometry.toBlocking(timeout: 3).single() }
        XCTAssertEqual(observed.frameID, .UNRECOGNIZED(77))
        XCTAssertEqual(observed.childFrameID, .bodyNed)
        XCTAssertTrue(try XCTUnwrap(observed.poseCovariance.covarianceMatrix.first).isNaN)
        XCTAssertEqual(observed.velocityCovariance.covarianceMatrix, [])
    }

    func testSyntheticPositionVelocityDoesNotSwapAxesOrUnits() throws {
        let wire = Mavsdk_Rpc_Telemetry_PositionVelocityNed.with {
            $0.position.northM = -12.5; $0.position.eastM = 3.25; $0.position.downM = 8.75
            $0.velocity.northMS = 0.375; $0.velocity.eastMS = -0.5; $0.velocity.downMS = 0.625
        }
        let observed = try withFixture({
            $0.subscribePositionVelocityNedReplies = [.with { $0.positionVelocityNed = wire }]
        }) { try $0.positionVelocityNed.toBlocking(timeout: 3).single() }
        XCTAssertEqual(observed, .init(position: .init(northM: -12.5, eastM: 3.25, downM: 8.75),
                                      velocity: .init(northMS: 0.375, eastMS: -0.5, downMS: 0.625)))
        XCTAssertEqual(observed.rpcPositionVelocityNed, wire)
    }

    func testSyntheticPoseRoutesRejectAbsentObservations() throws {
        try withFixture({
            $0.subscribePositionVelocityNedReplies = [.init()]
            $0.subscribeOdometryReplies = [.init()]
        }) {
            XCTAssertThrowsError(try $0.positionVelocityNed.toBlocking(timeout: 3).single()) {
                XCTAssertEqual(($0 as? Telemetry.RuntimeTelemetryError)?.description, "Missing positionVelocityNed payload")
            }
            XCTAssertThrowsError(try $0.odometry.toBlocking(timeout: 3).single()) {
                XCTAssertEqual(($0 as? Telemetry.RuntimeTelemetryError)?.description, "Missing odometry payload")
            }
        }
    }
}
