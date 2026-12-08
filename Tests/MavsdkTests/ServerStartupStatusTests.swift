import XCTest
@testable import MavsdkServer

final class ServerStartupStatusTests: XCTestCase {
    func testV4StartupStatusConversion() {
        XCTAssertTrue(MavsdkServer.startupSucceeded(status: 0))
        XCTAssertFalse(MavsdkServer.startupSucceeded(status: 1))
        XCTAssertFalse(MavsdkServer.startupSucceeded(status: 2))
        XCTAssertFalse(MavsdkServer.startupSucceeded(status: -1))
    }
    func testPreflightConvertsValidPortsWithoutNativeStartup() {
        for value in [0, 1, 65535] {
            XCTAssertEqual(MavsdkServer.validatedPort(value), Int32(value))
        }
    }

    func testInvalidPortsReturnBeforeNativeStartup() {
        for invalid in [Int.min, -1, 65536, Int.max] {
            XCTAssertNil(MavsdkServer.validatedPort(invalid))
            // Exercise the public preflight and the paired native init/destroy only.
            let server = MavsdkServer()
            XCTAssertFalse(server.run(systemAddress: "fixture:invalid", mavsdkServerPort: invalid))
        }
    }

}
