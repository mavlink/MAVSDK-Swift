import Foundation
import XCTest
@testable import Mavsdk

final class TransponderAltitudeCompatibilityTests: XCTestCase {
    func testPreviouslyEncodedReportKeepsDefaultAltitudeReference() throws {
        let legacy = Data([0x2d, 0x00, 0x00, 0xc0, 0x3f]) // Field 5: 1.5 metres.
        let wire = try Mavsdk_Rpc_Transponder_AdsbVehicle(serializedData: legacy)
        let model = Transponder.AdsbVehicle.translateFromRpc(wire)
        XCTAssertEqual(model.altitudeType, .pressureQnh)
        XCTAssertEqual(model.absoluteAltitudeM, 1.5)
        XCTAssertEqual(try model.rpcAdsbVehicle.serializedData(), legacy)
        let publicLegacy = Transponder.AdsbVehicle(icaoAddress: 0, latitudeDeg: 0, longitudeDeg: 0,
            absoluteAltitudeM: 1.5, headingDeg: 0, horizontalVelocityMS: 0, verticalVelocityMS: 0,
            callsign: "", emitterType: .noInfo, squawk: 0, tslcS: 0)
        XCTAssertEqual(model, publicLegacy)
    }

    func testGeometricAndFutureReferencesAreDistinctAndLossless() throws {
        let geometric = Data([0x20, 0x01, 0x2d, 0x00, 0x00, 0xc0, 0x3f])
        let future = Data([0x20, 0x5a, 0x2d, 0x00, 0x00, 0xc0, 0x3f])
        let first = Transponder.AdsbVehicle.translateFromRpc(
            try Mavsdk_Rpc_Transponder_AdsbVehicle(serializedData: geometric))
        let second = Transponder.AdsbVehicle.translateFromRpc(
            try Mavsdk_Rpc_Transponder_AdsbVehicle(serializedData: future))
        XCTAssertNotEqual(first, second)
        XCTAssertEqual(first.altitudeType, .geometric)
        XCTAssertEqual(second.altitudeType, .UNRECOGNIZED(90))
        XCTAssertEqual(try first.rpcAdsbVehicle.serializedData(), geometric)
        XCTAssertEqual(try second.rpcAdsbVehicle.serializedData(), future)
    }
}
