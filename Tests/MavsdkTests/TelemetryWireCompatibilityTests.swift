import Foundation
import XCTest
@testable import Mavsdk

final class TelemetryWireCompatibilityTests: XCTestCase {
    func testDecodesPositionResponseFromWireFixture() throws {
        // PositionResponse.position is field 1; Position has two doubles and two floats.
        // Keep the fixture independent of the generated encoder so field changes are visible.
        let bytes: [UInt8] = [
            0x0a, 0x1c,
            0x09, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0xf8, 0x3f,
            0x11, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x02, 0xc0,
            0x1d, 0x00, 0x00, 0xf7, 0x42,
            0x25, 0x00, 0x00, 0x88, 0x40,
        ]

        let response = try Mavsdk_Rpc_Telemetry_PositionResponse(serializedData: Data(bytes))
        XCTAssertTrue(response.hasPosition)
        XCTAssertEqual(
            Telemetry.Position.translateFromRpc(response.position),
            Telemetry.Position(
                latitudeDeg: 1.5,
                longitudeDeg: -2.25,
                absoluteAltitudeM: 123.5,
                relativeAltitudeM: 4.25
            )
        )
    }
}
