// Generated with the independent protoc encoder at schema revision 2d66477678d877ee5ff51c9e1eeab518a96dcd94.
import Foundation
import SwiftProtobuf
import XCTest
@testable import Mavsdk

final class V4SchemaWireCorpusTests: XCTestCase {
    private func verify<T: SwiftProtobuf.Message>(
        _ type: T.Type, base64: String, expectedJSON: String,
        file: StaticString = #filePath, line: UInt = #line
    ) throws {
        let wire = try XCTUnwrap(Data(base64Encoded: base64), file: file, line: line)
        let expected = Data(expectedJSON.utf8)
        let decoded = try T(serializedData: wire)
        XCTAssertEqual(try decoded.serializedData(), wire, file: file, line: line)
        let actualObject = try JSONSerialization.jsonObject(with: decoded.jsonUTF8Data()) as? NSDictionary
        let expectedObject = try JSONSerialization.jsonObject(with: expected) as? NSDictionary
        XCTAssertNotNil(actualObject, file: file, line: line)
        XCTAssertEqual(actualObject, expectedObject, file: file, line: line)
        XCTAssertEqual(try T(jsonUTF8Data: expected).serializedData(), wire, file: file, line: line)
    }
    func testInfoGetIdentificationResponse() throws {
        try verify(Mavsdk_Rpc_Info_GetIdentificationResponse.self, base64: "CgIIARIUCgd0ZXN0LWlkEP7//////////wE=", expectedJSON: #"{"identification":{"hardwareUid":"test-id","legacyUid":"18446744073709551614"},"infoResult":{"result":"RESULT_SUCCESS"}}"#)
    }
    func testInfoGetProductResponse() throws {
        try verify(Mavsdk_Rpc_Info_GetProductResponse.self, base64: "CgsIAxIHZml4dHVyZRIZCP3//////////wESA0xhYhgqIgVCZW5jaA==", expectedJSON: #"{"infoResult":{"result":"RESULT_NO_SYSTEM","resultStr":"fixture"},"product":{"productId":42,"productName":"Bench","vendorId":-3,"vendorName":"Lab"}}"#)
    }
    func testInfoGetVersionResponse() throws {
        try verify(Mavsdk_Rpc_Info_GetVersionResponse.self, base64: "CgIIARIuCAQQAxgBIAgoCTAKOBRAFUgWUgxmaXh0dXJlLWNvcmVaCmZpeHR1cmUtb3NgBA==", expectedJSON: #"{"infoResult":{"result":"RESULT_SUCCESS"},"version":{"flightSwGitHash":"fixture-core","flightSwMajor":4,"flightSwMinor":3,"flightSwPatch":1,"flightSwVendorMajor":8,"flightSwVendorMinor":9,"flightSwVendorPatch":10,"flightSwVersionType":"FLIGHT_SOFTWARE_VERSION_TYPE_RC","osSwGitHash":"fixture-os","osSwMajor":20,"osSwMinor":21,"osSwPatch":22}}"#)
    }
    func testInfoGetSpeedFactorResponse() throws {
        try verify(Mavsdk_Rpc_Info_GetSpeedFactorResponse.self, base64: "CgIIAREAAAAAAADkPw==", expectedJSON: #"{"infoResult":{"result":"RESULT_SUCCESS"},"speedFactor":0.625}"#)
    }
    func testComponentMetadataGetMetadataResponse() throws {
        try verify(Mavsdk_Rpc_ComponentMetadata_GetMetadataResponse.self, base64: "CgASBAoCe30=", expectedJSON: #"{"componentMetadataResult":{},"response":{"jsonMetadata":"{}"}}"#)
    }
    func testComponentMetadataGetMetadataRequest() throws {
        try verify(Mavsdk_Rpc_ComponentMetadata_GetMetadataRequest.self, base64: "CP////8PEAE=", expectedJSON: #"{"compid":4294967295,"metadataType":"METADATA_TYPE_PARAMETER"}"#)
    }
    func testComponentMetadataMetadataAvailableResponse() throws {
        try verify(Mavsdk_Rpc_ComponentMetadata_MetadataAvailableResponse.self, base64: "CggIHRACGgJ7fQ==", expectedJSON: #"{"data":{"compid":29,"jsonMetadata":"{}","type":"METADATA_TYPE_EVENTS"}}"#)
    }
    func testLogFilesGetEntriesResponse() throws {
        try verify(Mavsdk_Rpc_LogFiles_GetEntriesResponse.self, base64: "CgIIARIeCAUSFDIwMjYtMDEtMDFUMDA6MDA6MDBaGP////8PEgIIAg==", expectedJSON: #"{"entries":[{"date":"2026-01-01T00:00:00Z","id":5,"sizeBytes":4294967295},{"id":2}],"logFilesResult":{"result":"RESULT_SUCCESS"}}"#)
    }
    func testTelemetryScaledPressureResponse() throws {
        try verify(Mavsdk_Rpc_Telemetry_ScaledPressureResponse.self, base64: "Ch0IgYCAgICAgBAVAFB9RB0AAAC/JQAAoMAtAAAgQA==", expectedJSON: #"{"scaledPressure":{"absolutePressureHpa":1013.25,"differentialPressureHpa":-0.5,"differentialPressureTemperatureDeg":2.5,"temperatureDeg":-5,"timestampUs":"9007199254740993"}}"#)
    }
    func testTelemetryAltitudeResponse() throws {
        try verify(Mavsdk_Rpc_Telemetry_AltitudeResponse.self, base64: "CicNAABAQBUAAPdCHQAAAEAlAACIQC0AAMB/NQAAgD84gYCAgICAgBA=", expectedJSON: #"{"altitude":{"altitudeAmslM":123.5,"altitudeLocalM":2,"altitudeMonotonicM":3,"altitudeRelativeM":4.25,"altitudeTerrainM":"NaN","bottomClearanceM":1,"timestampUs":"9007199254740993"}}"#)
    }
    func testTelemetryDistanceSensorResponse() throws {
        try verify(Mavsdk_Rpc_Telemetry_DistanceSensorResponse.self, base64: "CisNAAAAPxUAAIBBHQAAUEAiGg0AAEjBFQAAyEAdAAC2QiD///////////8B", expectedJSON: #"{"distanceSensor":{"currentDistanceM":3.25,"maximumDistanceM":16,"minimumDistanceM":0.5,"orientation":{"pitchDeg":6.25,"rollDeg":-12.5,"timestampUs":"18446744073709551615","yawDeg":91}}}"#)
    }
    func testTelemetryGroundTruthResponse() throws {
        try verify(Mavsdk_Rpc_Telemetry_GroundTruthResponse.self, base64: "CiIJAAAAAACAKMARAAAAAADgRUAdAACQQCD///////////8B", expectedJSON: #"{"groundTruth":{"absoluteAltitudeM":4.5,"latitudeDeg":-12.25,"longitudeDeg":43.75,"timestampUs":"18446744073709551615"}}"#)
    }
    func testTelemetryFixedwingMetricsResponse() throws {
        try verify(Mavsdk_Rpc_Telemetry_FixedwingMetricsResponse.self, base64: "Ch4NAABcQRUAADxCHQAAgL4lAAAoQS0AQKdDNQAAZEE=", expectedJSON: #"{"fixedwingMetrics":{"absoluteAltitudeM":14.25,"airspeedMS":13.75,"climbRateMS":-0.25,"groundspeedMS":10.5,"headingDeg":334.5,"throttlePercentage":47}}"#)
    }
    func testLogStreamingLogStreamingRawResponse() throws {
        try verify(Mavsdk_Rpc_LogStreaming_LogStreamingRawResponse.self, base64: "CgoKCEFBSCsvdz09", expectedJSON: #"{"loggingRaw":{"dataBase64":"AAH+/w=="}}"#)
    }
    func testTelemetryOdometryResponse() throws {
        try verify(Mavsdk_Rpc_Telemetry_OdometryResponse.self, base64: "CjkIi4CAgICAgBAQEBhNIg8NAADAvxUAABBAHQAASEAqBw0AAIA/KBFCDgoMAAAAPgAAIL8AAOA/SgA=", expectedJSON: #"{"odometry":{"childFrameId":77,"frameId":"MAV_FRAME_VISION_NED","poseCovariance":{"covarianceMatrix":[0.125,-0.625,1.75]},"positionBody":{"xM":-1.5,"yM":2.25,"zM":3.125},"q":{"timestampUs":"17","w":1},"timeUsec":"9007199254741003","velocityCovariance":{}}}"#)
    }
    func testTelemetryPositionVelocityNedResponse() throws {
        try verify(Mavsdk_Rpc_Telemetry_PositionVelocityNedResponse.self, base64: "CiIKDw0AAEjBFQAAUEAdAAAMQRIPDQAAwD4VAAAAvx0AACA/", expectedJSON: #"{"positionVelocityNed":{"position":{"downM":8.75,"eastM":3.25,"northM":-12.5},"velocity":{"downMS":0.625,"eastMS":-0.5,"northMS":0.375}}}"#)
    }
    func testCameraModeResponse() throws {
        try verify(Mavsdk_Rpc_Camera_ModeResponse.self, base64: "CgUIFxDHAQ==", expectedJSON: #"{"update":{"componentId":23,"mode":199}}"#)
    }
    func testCameraCurrentSettingsResponse() throws {
        try verify(Mavsdk_Rpc_Camera_CurrentSettingsResponse.self, base64: "CiwIDhIoCgdkaXNwbGF5Eg9EaXNwbGF5IHByb2ZpbGUaDAoDZGF5EgVDYWbDqQ==", expectedJSON: #"{"update":{"componentId":14,"currentSettings":[{"option":{"optionDescription":"Café","optionId":"day"},"settingDescription":"Display profile","settingId":"display"}]}}"#)
    }
    func testCameraPossibleSettingOptionsResponse() throws {
        try verify(Mavsdk_Rpc_Camera_PossibleSettingOptionsResponse.self, base64: "Ch4IGxIaCBsSB3ByZXZpZXciBAoCNTAiBQoDMTUwKAE=", expectedJSON: #"{"update":{"componentId":27,"settingOptions":[{"componentId":27,"isRange":true,"options":[{"optionId":"50"},{"optionId":"150"}],"settingId":"preview"}]}}"#)
    }
    func testParamGetParamIntRequest() throws {
        try verify(Mavsdk_Rpc_Param_GetParamIntRequest.self, base64: "CghERU1PX0lOVA==", expectedJSON: #"{"name":"DEMO_INT"}"#)
    }
    func testParamGetParamIntResponseValue() throws {
        try verify(Mavsdk_Rpc_Param_GetParamIntResponse.self, base64: "CgIIARCAgICA+P////8B", expectedJSON: #"{"paramResult":{"result":"RESULT_SUCCESS"},"value":-2147483648}"#)
    }
    func testParamGetParamIntResponseError() throws {
        try verify(Mavsdk_Rpc_Param_GetParamIntResponse.self, base64: "ChcIEBITRml4dHVyZSByZWFkIGZhaWxlZA==", expectedJSON: #"{"paramResult":{"result":"RESULT_READ_FAIL","resultStr":"Fixture read failed"}}"#)
    }
    func testParamGetParamFloatRequest() throws {
        try verify(Mavsdk_Rpc_Param_GetParamFloatRequest.self, base64: "CglERU1PX0ZSQUM=", expectedJSON: #"{"name":"DEMO_FRAC"}"#)
    }
    func testParamGetParamFloatResponseValue() throws {
        try verify(Mavsdk_Rpc_Param_GetParamFloatResponse.self, base64: "CgIIARUAACC/", expectedJSON: #"{"paramResult":{"result":"RESULT_SUCCESS"},"value":-0.625}"#)
    }
    func testParamGetParamFloatResponseError() throws {
        try verify(Mavsdk_Rpc_Param_GetParamFloatResponse.self, base64: "ChcIEBITRml4dHVyZSByZWFkIGZhaWxlZA==", expectedJSON: #"{"paramResult":{"result":"RESULT_READ_FAIL","resultStr":"Fixture read failed"}}"#)
    }
    func testParamGetParamCustomRequest() throws {
        try verify(Mavsdk_Rpc_Param_GetParamCustomRequest.self, base64: "CgpERU1PX0xBQkVM", expectedJSON: #"{"name":"DEMO_LABEL"}"#)
    }
    func testParamGetParamCustomResponseValue() throws {
        try verify(Mavsdk_Rpc_Param_GetParamCustomResponse.self, base64: "CgIIARIJY2Fmw6kg6Zuq", expectedJSON: #"{"paramResult":{"result":"RESULT_SUCCESS"},"value":"café 雪"}"#)
    }
    func testParamGetParamCustomResponseError() throws {
        try verify(Mavsdk_Rpc_Param_GetParamCustomResponse.self, base64: "ChcIEBITRml4dHVyZSByZWFkIGZhaWxlZA==", expectedJSON: #"{"paramResult":{"result":"RESULT_READ_FAIL","resultStr":"Fixture read failed"}}"#)
    }
    func testParamGetAllParamsRequest() throws {
        try verify(Mavsdk_Rpc_Param_GetAllParamsRequest.self, base64: "", expectedJSON: #"{}"#)
    }
    func testParamGetAllParamsResponseMixed() throws {
        try verify(Mavsdk_Rpc_Param_GetAllParamsResponse.self, base64: "CikKDgoBQhD+//////////8BCgMKAUESCAoBRhUAAKA/GggKAVMSA+Kckw==", expectedJSON: #"{"params":{"customParams":[{"name":"S","value":"✓"}],"floatParams":[{"name":"F","value":1.25}],"intParams":[{"name":"B","value":-2},{"name":"A"}]}}"#)
    }
    func testParamGetAllParamsResponseEmpty() throws {
        try verify(Mavsdk_Rpc_Param_GetAllParamsResponse.self, base64: "CgA=", expectedJSON: #"{"params":{}}"#)
    }
    func testParamGetAllParamsResponseMissing() throws {
        try verify(Mavsdk_Rpc_Param_GetAllParamsResponse.self, base64: "", expectedJSON: #"{}"#)
    }
    func testCameraCameraListResponseInventory() throws {
        try verify(Mavsdk_Rpc_Camera_CameraListResponse.self, base64: "CjMKKggREgdBdGVsaWVyGgjDiWJhdWNoZSUAAPBALQAAiEA1AABgQDi4F0DQDwoFCCoaAUI=", expectedJSON: #"{"cameraList":{"cameras":[{"componentId":17,"focalLengthMm":7.5,"horizontalResolutionPx":3000,"horizontalSensorSizeMm":4.25,"modelName":"Ébauche","vendorName":"Atelier","verticalResolutionPx":2000,"verticalSensorSizeMm":3.5},{"componentId":42,"modelName":"B"}]}}"#)
    }
    func testCameraCameraListResponseEmpty() throws {
        try verify(Mavsdk_Rpc_Camera_CameraListResponse.self, base64: "CgA=", expectedJSON: #"{"cameraList":{}}"#)
    }
    func testCameraCameraListResponseMissing() throws {
        try verify(Mavsdk_Rpc_Camera_CameraListResponse.self, base64: "", expectedJSON: #"{}"#)
    }
    func testCameraStorageResponseReport() throws {
        try verify(Mavsdk_Rpc_Camera_StorageResponse.self, base64: "ChsIKhIXCBslAAAgQC0AAPBANQAAIEFIAlADWAI=", expectedJSON: #"{"update":{"componentId":42,"storage":{"availableStorageMib":7.5,"componentId":27,"storageId":3,"storageStatus":"STORAGE_STATUS_FORMATTED","storageType":"STORAGE_TYPE_SD","totalStorageMib":10,"usedStorageMib":2.5}}}"#)
    }
    func testCameraStorageResponseUnknownTypes() throws {
        try verify(Mavsdk_Rpc_Camera_StorageResponse.self, base64: "CgYSBEhlWGY=", expectedJSON: #"{"update":{"storage":{"storageStatus":101,"storageType":102}}}"#)
    }
    func testCameraStorageResponseEmptyReport() throws {
        try verify(Mavsdk_Rpc_Camera_StorageResponse.self, base64: "CgISAA==", expectedJSON: #"{"update":{"storage":{}}}"#)
    }
    func testCameraStorageResponseMissingReport() throws {
        try verify(Mavsdk_Rpc_Camera_StorageResponse.self, base64: "CgA=", expectedJSON: #"{"update":{}}"#)
    }
    func testCameraStorageResponseMissingUpdate() throws {
        try verify(Mavsdk_Rpc_Camera_StorageResponse.self, base64: "", expectedJSON: #"{}"#)
    }
    func testFtpListDirectoryResponseInventory() throws {
        try verify(Mavsdk_Rpc_Ftp_ListDirectoryResponse.self, base64: "CgIIARI1CgkKBUNhZsOpEAIKHQoLZXhhbXBsZS50eHQQARj///////////8BIOgHCgkKBW90aGVyEGM=", expectedJSON: #"{"data":{"entries":[{"entryType":"ENTRY_TYPE_DIRECTORY","name":"Café"},{"entryType":"ENTRY_TYPE_FILE","modificationTimeS":"1000","name":"example.txt","sizeBytes":"18446744073709551615"},{"entryType":99,"name":"other"}]},"ftpResult":{"result":"RESULT_SUCCESS"}}"#)
    }
    func testFtpListDirectoryResponseEmpty() throws {
        try verify(Mavsdk_Rpc_Ftp_ListDirectoryResponse.self, base64: "CgIIARIA", expectedJSON: #"{"data":{},"ftpResult":{"result":"RESULT_SUCCESS"}}"#)
    }
    func testFtpListDirectoryResponseMissing() throws {
        try verify(Mavsdk_Rpc_Ftp_ListDirectoryResponse.self, base64: "CgIIAQ==", expectedJSON: #"{"ftpResult":{"result":"RESULT_SUCCESS"}}"#)
    }
    func testFtpListDirectoryResponseFailure() throws {
        try verify(Mavsdk_Rpc_Ftp_ListDirectoryResponse.self, base64: "ChMIAxIPZml4dHVyZSB0aW1lb3V0", expectedJSON: #"{"ftpResult":{"result":"RESULT_TIMEOUT","resultStr":"fixture timeout"}}"#)
    }
}
