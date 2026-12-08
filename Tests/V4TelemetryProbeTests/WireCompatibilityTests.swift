import Foundation
import SwiftProtobuf
import XCTest
@testable import V4TelemetryProbe

final class V4TelemetryWireCompatibilityTests: XCTestCase {
    private func check<M: SwiftProtobuf.Message & Equatable>(
        _ type: M.Type, bytes: [UInt8], file: StaticString = #filePath, line: UInt = #line
    ) throws {
        let payload = Data(bytes)
        let wire = try M(serializedData: payload)
        XCTAssertEqual(try wire.serializedData(), payload, file: file, line: line)
        XCTAssertEqual(try M(jsonUTF8Data: wire.jsonUTF8Data()), wire, file: file, line: line)
        let unknown = Data([0x98, 0x06, 0x2a]) // Unknown field 99, value 42.
        let extended = try M(serializedData: payload + unknown)
        XCTAssertNotEqual(extended, wire, file: file, line: line)
        XCTAssertEqual(try extended.serializedData(), payload + unknown, file: file, line: line)
    }

    func testPositionWireCompatibility() throws {
        // Fixed64 30.0 and -97.0, followed by fixed32 150.0 and 2.0.
        let fields: [UInt8] = [9,0,0,0,0,0,0,62,64,17,0,0,0,0,0,64,88,192,29,0,0,22,67,37,0,0,0,64]
        try check(Mavsdk_Rpc_Telemetry_Position.self, bytes: fields)
        try check(Mavsdk_Rpc_Telemetry_PositionResponse.self, bytes: [10, UInt8(fields.count)] + fields)
        try check(Mavsdk_Rpc_Telemetry_SubscribePositionRequest.self, bytes: [])
        var response = try Mavsdk_Rpc_Telemetry_PositionResponse(serializedData: Data([10, UInt8(fields.count)] + fields))
        XCTAssertEqual(response.position.absoluteAltitudeM, 150)
        XCTAssertEqual(response.position.relativeAltitudeM, 2)
        response.clearPosition()
        XCTAssertFalse(response.hasPosition)
        XCTAssertEqual(response.position, .init())
    }

    func testAttitudeWireCompatibility() throws {
        // Float 1.0, 2.0, 80.0, then timestamp 1000 μs.
        let fields: [UInt8] = [13,0,0,128,63,21,0,0,0,64,29,0,0,160,66,32,232,7]
        try check(Mavsdk_Rpc_Telemetry_EulerAngle.self, bytes: fields)
        try check(Mavsdk_Rpc_Telemetry_AttitudeEulerResponse.self, bytes: [10, UInt8(fields.count)] + fields)
        try check(Mavsdk_Rpc_Telemetry_SubscribeAttitudeEulerRequest.self, bytes: [])
        var response = try Mavsdk_Rpc_Telemetry_AttitudeEulerResponse(serializedData: Data([10, UInt8(fields.count)] + fields))
        XCTAssertEqual(response.attitudeEuler.pitchDeg, 2)
        XCTAssertEqual(response.attitudeEuler.timestampUs, 1000)
        response.clearAttitudeEuler()
        XCTAssertFalse(response.hasAttitudeEuler)
        XCTAssertEqual(response.attitudeEuler, .init())
    }
}
