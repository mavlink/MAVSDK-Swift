import Foundation
import XCTest
@testable import Mavsdk

final class V44PublicArchiveCompatibilityTests: XCTestCase {
    func testExplicitUnknownNumericObservationsRemainNaN() throws {
        // Independently written protobuf fixed32 fields 5, 6 and 8.
        // v4.4 adds generator defaults but leaves their wire tags/types intact.
        let bytes = Data([
            0x2d, 0x00, 0x00, 0xc0, 0x7f,
            0x35, 0x00, 0x00, 0xc0, 0x7f,
            0x45, 0x00, 0x00, 0xc0, 0x7f,
        ])
        let sample = try Mavsdk_Rpc_TelemetryServer_RawGps(serializedData: bytes)
        XCTAssertTrue(sample.hdop.isNaN)
        XCTAssertTrue(sample.vdop.isNaN)
        XCTAssertTrue(sample.cogDeg.isNaN)
        XCTAssertEqual(try sample.serializedData(), bytes)
    }

    func testOmittedScalarsKeepExistingProto3DecodingSemantics() throws {
        let sample = try Mavsdk_Rpc_TelemetryServer_RawGps(serializedData: Data())
        XCTAssertEqual(sample.hdop, 0)
        XCTAssertEqual(sample.vdop, 0)
        XCTAssertEqual(sample.cogDeg, 0)
    }
}
