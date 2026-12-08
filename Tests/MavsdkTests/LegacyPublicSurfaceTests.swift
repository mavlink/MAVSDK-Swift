import XCTest
@testable import Mavsdk

final class LegacyPublicSurfaceTests: XCTestCase {
    func testLegacyConstructorsStillWorkAsFunctionValues() {
        let makeFlightInfo: (UInt32, UInt64) -> Info.FlightInfo = Info.FlightInfo.init
        XCTAssertEqual(makeFlightInfo(3, 9).durationSinceArmingMs, 0)

        let makeVersion: (Int32, Int32, Int32, Int32, Int32, Int32, Int32, Int32, Int32, String, String) -> Info.Version = Info.Version.init
        XCTAssertEqual(makeVersion(1, 2, 3, 4, 5, 6, 7, 8, 9, "flight", "os").flightSwGitHash, "flight")

        let makeBattery: (UInt32, Float, Float) -> Telemetry.Battery = Telemetry.Battery.init
        XCTAssertEqual(makeBattery(7, 11.5, 0.6), makeBattery(7, 11.5, 0.6))

        let makeGroundTruth: (Double, Double, Float) -> TelemetryServer.GroundTruth = TelemetryServer.GroundTruth.init
        XCTAssertEqual(makeGroundTruth(1, 2, 3).timestampUs, 0)

        let makeMetrics: (Float, Float, Float) -> TelemetryServer.FixedwingMetrics = TelemetryServer.FixedwingMetrics.init
        XCTAssertEqual(makeMetrics(1, 2, 3).groundspeedMS, 0)
    }

    func testLegacyEnumSwitchesStayExhaustiveAndNewCodesRoundTrip() {
        func oldParamSwitch(_ result: Param.ParamResult.Result) -> Int {
            switch result {
            case .unknown, .success, .timeout, .connectionError, .wrongType, .paramNameTooLong,
                 .noSystem, .paramValueTooLong:
                return 0
            case .UNRECOGNIZED(let number):
                return number
            }
        }
        func oldFtpSwitch(_ result: Ftp.FtpResult.Result) -> Int {
            switch result {
            case .unknown, .success, .next, .timeout, .busy, .fileIoError, .fileExists, .fileDoesNotExist,
                 .fileProtected, .invalidParameter, .unsupported, .protocolError, .noSystem:
                return 0
            case .UNRECOGNIZED(let number):
                return number
            }
        }
        func oldLogSwitch(_ result: LogFiles.LogFilesResult.Result) -> Int {
            switch result {
            case .unknown, .success, .next, .noLogfiles, .timeout, .invalidArgument, .fileOpenFailed, .noSystem:
                return 0
            case .UNRECOGNIZED(let number):
                return number
            }
        }
        XCTAssertEqual(oldParamSwitch(.readFail), 16)
        XCTAssertEqual(oldFtpSwitch(.directoryNotEmpty), 13)
        XCTAssertEqual(oldLogSwitch(.cancelled), 8)
        XCTAssertEqual(Param.ParamResult.Result.readFail.rpcResult, .readFail)
        XCTAssertEqual(Ftp.FtpResult.Result.directoryNotEmpty.rpcResult, .directoryNotEmpty)
        XCTAssertEqual(LogFiles.LogFilesResult.Result.cancelled.rpcResult, .cancelled)
    }
}
