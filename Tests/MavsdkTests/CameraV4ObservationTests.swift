import GRPC
import NIO
import RxBlocking
import RxSwift
import XCTest
@testable import Mavsdk

final class CameraV4ObservationTests: XCTestCase {
    private func withCamera<T>(_ setup: (CameraObservationFixture) -> Void,
                               _ run: (Camera) throws -> T) throws -> T {
        let fixture = CameraObservationFixture()
        setup(fixture)
        let group = MultiThreadedEventLoopGroup(numberOfThreads: 2)
        defer { try? group.syncShutdownGracefully() }
        let server = try Server.insecure(group: group).withServiceProviders([fixture])
            .bind(host: "127.0.0.1", port: 0).wait()
        defer { _ = try? server.close().wait() }
        let port = try XCTUnwrap(server.channel.localAddress?.port)
        let channel = ClientConnection.insecure(group: group).connect(host: "127.0.0.1", port: port)
        defer { _ = try? channel.close().wait() }
        return try run(Camera(service: .init(channel: channel), scheduler: ConcurrentDispatchQueueScheduler(qos: .default),
                              eventLoopGroup: group))
    }

    func testGetSettingRejectsInvalidComponentBeforeCallingTheServer() throws {
        let setting = Camera.Setting(settingID: "fixture", settingDescription: "",
                                     option: .init(optionID: "choice", optionDescription: ""), isRange: false)
        try withCamera({ _ in }) { client in
            for id: Int32 in [-1, 0, 256] {
                XCTAssertThrowsError(try client.getSetting(componentID: id, setting: setting)
                    .toBlocking(timeout: 3).single()) {
                    XCTAssertEqual(($0 as? Camera.CameraError)?.code, .wrongArgument)
                }
            }
        }
    }

    func testGetSettingDistinguishesMissingEnvelopeFromMissingSetting() throws {
        let setting = Camera.Setting(settingID: "fixture", settingDescription: "",
                                     option: .init(optionID: "choice", optionDescription: ""), isRange: false)
        let replies: [(Mavsdk_Rpc_Camera_GetSettingResponse, String)] = [
            (.init(), "Missing camera result"),
            (.with { $0.cameraResult.result = .success }, "Missing camera setting")
        ]
        for (reply, message) in replies {
            try withCamera({ $0.settingReply = reply }) { client in
                XCTAssertThrowsError(try client.getSetting(componentID: 37, setting: setting)
                    .toBlocking(timeout: 3).single()) {
                    XCTAssertEqual(($0 as? Camera.RuntimeCameraError)?.description, message)
                }
            }
        }
    }

    func testLegacySelectionScopesPhotoListingAndRejectsOutOfRangeIndex() throws {
        try withCamera({ fixture in
            fixture.photoComponent = 102
            fixture.photoReply.cameraResult.result = .success
        }) { client in
            XCTAssertThrowsError(try client.selectCamera(cameraID: 6).asObservable().toBlocking(timeout: 3).toArray()) {
                XCTAssertEqual(($0 as? Camera.CameraError)?.code, .wrongArgument)
            }
            let result = try client.selectCamera(cameraID: 2)
                .andThen(client.listPhotos(photosRange: .sinceConnection)).toBlocking(timeout: 3).single()
            XCTAssertEqual(result, [])
        }
    }

    func testInventoryRetainsOrderedOpaqueIDsAndLegacyProjection() throws {
        let first = Mavsdk_Rpc_Camera_Information.with {
            $0.componentID = 27; $0.vendorName = "Atelier"; $0.modelName = "Ébauche"
            $0.focalLengthMm = 7.5; $0.horizontalSensorSizeMm = 4.25
            $0.verticalSensorSizeMm = 3.5; $0.horizontalResolutionPx = 3000
            $0.verticalResolutionPx = 2000
        }
        var second = first
        second.componentID = 12
        try withCamera({
            $0.subscribeCameraListReplies = [
                .with { $0.cameraList = .with { $0.cameras = [first, second] } },
                .with { $0.cameraList = .init() }
            ]
        }) {
            let snapshots = try $0.cameraInventory.toBlocking(timeout: 3).toArray()
            XCTAssertEqual(snapshots.map { $0.map(\.rpcInformation) }, [[first, second], []])
            XCTAssertEqual(snapshots.first?.map(\.componentID), [27, 12])
            XCTAssertNotEqual(snapshots.first?.first, snapshots.first?.last)
            XCTAssertEqual(try $0.information.toBlocking(timeout: 3).toArray(), snapshots.flatMap { $0 })
        }
    }

    func testMissingInventoryIsNotAnEmptySnapshot() throws {
        try withCamera({ $0.subscribeCameraListReplies = [.init()] }) {
            XCTAssertThrowsError(try $0.cameraInventory.toBlocking(timeout: 3).single()) {
                XCTAssertEqual(($0 as? Camera.RuntimeCameraError)?.description, "Missing camera inventory")
            }
        }
    }

    func testInventoryPreservesRPCStatus() throws {
        try withCamera({ $0.status = GRPCStatus(code: .unavailable, message: "test fixture") }) {
            XCTAssertThrowsError(try $0.cameraInventory.toBlocking(timeout: 3).toArray()) {
                XCTAssertEqual(($0 as? GRPCStatus)?.code, .unavailable)
            }
        }
    }

    func testLegacyInformationInitializerRemainsSourceCompatible() {
        let legacy = Camera.Information(vendorName: "A", modelName: "B", focalLengthMm: 2,
                                        horizontalSensorSizeMm: 3, verticalSensorSizeMm: 4,
                                        horizontalResolutionPx: 5, verticalResolutionPx: 6)
        XCTAssertEqual(legacy.componentID, 0)
        XCTAssertEqual(Camera.Information.translateFromRpc(legacy.rpcInformation), legacy)
    }

    func testStorageReportsPreserveIDsValuesAndExtensibleEnums() throws {
        let base = Mavsdk_Rpc_Camera_Storage.with {
            $0.componentID = 9; $0.usedStorageMib = 0.625
            $0.availableStorageMib = 7.375; $0.totalStorageMib = 8
            $0.mediaFolderName = "fixture café"; $0.storageID = 4
        }
        let codes: [(Int, Int)] = [(0,0),(1,1),(2,2),(3,3),(101,7),(2,254),(3,102)]
        let reports = codes.map { status, kind in Mavsdk_Rpc_Camera_Storage.with {
            $0 = base; $0.storageStatus = .init(rawValue: status)!; $0.storageType = .init(rawValue: kind)!
        } }
        try withCamera({ fixture in
            fixture.subscribeStorageReplies = reports.map { report in
                .with { $0.update = .with { $0.componentID = 42; $0.storage = report } }
            }
        }) {
            let events = try $0.storageByComponent.toBlocking(timeout: 3).toArray()
            XCTAssertEqual(events.map(\.componentID), Array(repeating: 42, count: reports.count))
            XCTAssertEqual(events.map { $0.value.rpcStatus }, reports)
            XCTAssertEqual(try $0.status.toBlocking(timeout: 3).toArray(), events.map(\.value))
        }
    }

    func testStorageDistinguishesEmptyReportFromMissingFields() throws {
        try withCamera({ $0.subscribeStorageReplies = [.with { $0.update = .with { $0.storage = .init() } }] }) {
            XCTAssertEqual(try $0.storageByComponent.toBlocking(timeout: 3).single().value.rpcStatus, .init())
        }
        for (reply, expected) in [(Mavsdk_Rpc_Camera_StorageResponse(), "Missing storage update"),
                                  (.with { $0.update = .init() }, "Missing storage report")] {
            try withCamera({ $0.subscribeStorageReplies = [reply] }) {
                XCTAssertThrowsError(try $0.storageByComponent.toBlocking(timeout: 3).single()) {
                    XCTAssertEqual(($0 as? Camera.RuntimeCameraError)?.description, expected)
                }
            }
        }
    }

    func testLegacyStatusInitializerRetainsItsOriginalShape() {
        let value = Camera.Status(videoOn: false, photoIntervalOn: false, usedStorageMib: 1,
                                  availableStorageMib: 3, totalStorageMib: 4, recordingTimeS: 0,
                                  mediaFolderName: "sample", storageStatus: .formatted,
                                  storageID: 4, storageType: .sd)
        XCTAssertEqual(value.componentID, 0)
        XCTAssertEqual(Camera.Status.translateFromRpc(value.rpcStatus), value)
    }

    func testModeObservationsRetainWhichCameraAndFutureModes() throws {
        try withCamera({
            $0.subscribeModeReplies = [0, 1, 2, 199].enumerated().map { index, raw in
                .with { $0.update = .with { $0.componentID = Int32(index + 20); $0.mode = .init(rawValue: raw)! } }
            }
        }) {
            let observed = try $0.modeByComponent.toBlocking(timeout: 3).toArray()
            XCTAssertEqual(observed.map(\.componentID), [20, 21, 22, 23])
            let values: [Camera.Mode] = [.unknown, .photo, .video, .UNRECOGNIZED(199)]
            XCTAssertEqual(observed.map(\.value), values)
            XCTAssertEqual(observed.map { $0.value.rpcMode.rawValue }, [0, 1, 2, 199])
            XCTAssertEqual(try $0.mode.toBlocking(timeout: 3).toArray(), values)
        }
    }

    func testCurrentSettingsPreserveDescriptionsAndExplicitEmptyList() throws {
        let option = Mavsdk_Rpc_Camera_Option.with { $0.optionID = "day"; $0.optionDescription = "Café" }
        let setting = Mavsdk_Rpc_Camera_Setting.with {
            $0.settingID = "display"; $0.settingDescription = "Display profile"; $0.option = option
        }
        try withCamera({
            $0.subscribeCurrentSettingsReplies = [
                .with { $0.update = .with { $0.componentID = 14; $0.currentSettings = [setting] } },
                .with { $0.update = .with { $0.componentID = 15 } }
            ]
        }) {
            let observed = try $0.currentSettingsByComponent.toBlocking(timeout: 3).toArray()
            XCTAssertEqual(observed.map(\.componentID), [14, 15])
            XCTAssertEqual(observed.map { $0.value.map(\.rpcSetting) }, [[setting], []])
            XCTAssertEqual(try $0.currentSettings.toBlocking(timeout: 3).toArray(), observed.map(\.value))
        }
    }

    func testRangeOptionsPreserveBothIDsAndOrderedValues() throws {
        let wire = Mavsdk_Rpc_Camera_SettingOptions.with {
            $0.componentID = 27; $0.settingID = "billing-preview"; $0.settingDescription = "Preview scale"
            $0.isRange = true
            $0.options = ["50", "150", "10"].map { value in .with { $0.optionID = value } }
        }
        try withCamera({
            $0.subscribePossibleSettingOptionsReplies = [.with {
                $0.update = .with { $0.componentID = 27; $0.settingOptions = [wire] }
            }]
        }) {
            let observation = try $0.possibleSettingOptionsByComponent.toBlocking(timeout: 3).single()
            XCTAssertEqual(observation.componentID, 27)
            let setting = try XCTUnwrap(observation.value.first)
            XCTAssertEqual(setting.componentID, 27)
            XCTAssertTrue(setting.isRange)
            XCTAssertEqual(setting.options.map(\.optionID), ["50", "150", "10"])
            XCTAssertEqual(setting.rpcSettingOptions, wire)
            XCTAssertEqual(try $0.possibleSettingOptions.toBlocking(timeout: 3).single(), [setting])
        }
    }

    func testMissingUpdatesDoNotInventModeOrEmptyLists() throws {
        try withCamera({
            $0.subscribeModeReplies = [.init()]
            $0.subscribeCurrentSettingsReplies = [.init()]
            $0.subscribePossibleSettingOptionsReplies = [.init()]
        }) {
            XCTAssertThrowsError(try $0.mode.toBlocking(timeout: 3).single()) {
                XCTAssertEqual(($0 as? Camera.RuntimeCameraError)?.description, "Missing mode update")
            }
            XCTAssertThrowsError(try $0.currentSettings.toBlocking(timeout: 3).single()) {
                XCTAssertEqual(($0 as? Camera.RuntimeCameraError)?.description, "Missing currentSettings update")
            }
            XCTAssertThrowsError(try $0.possibleSettingOptions.toBlocking(timeout: 3).single()) {
                XCTAssertEqual(($0 as? Camera.RuntimeCameraError)?.description, "Missing possibleSettingOptions update")
            }
        }
    }

    func testStreamFailureRemainsTransportError() throws {
        try withCamera({ $0.status = .init(code: .unavailable, message: "offline fixture") }) {
            XCTAssertThrowsError(try $0.mode.toBlocking(timeout: 3).toArray()) {
                XCTAssertEqual(($0 as? GRPCStatus)?.code, .unavailable)
            }
        }
    }
    func testCaptureMetadataPreservesComponentAndWideTimestamp() throws {
        var first = Mavsdk_Rpc_Camera_CaptureInfo()
        first.componentID = 37
        first.position = .init()
        first.attitudeQuaternion = .init()
        first.attitudeEulerAngle = .init()
        first.timeUtcUs = UInt64.max
        first.index = 8
        var second = first
        second.componentID = 42
        try withCamera({ fixture in
            fixture.subscribeCaptureInfoReplies = [first, second].map { report in .with { $0.captureInfo = report } }
        }) {
            let models = try $0.captureInfo.toBlocking(timeout: 3).toArray()
            XCTAssertEqual(models.map(\.componentID), [37, 42])
            XCTAssertEqual(models.map(\.rpcCaptureInfo), [first, second])
            XCTAssertNotEqual(models.first, models.last)
        }
    }

    func testCaptureMetadataDoesNotInventMissingValue() throws {
        try withCamera({ $0.subscribeCaptureInfoReplies = [.init()] }) {
            XCTAssertThrowsError(try $0.captureInfo.toBlocking(timeout: 3).single()) {
                XCTAssertEqual(($0 as? Camera.RuntimeCameraError)?.description, "Missing capture metadata")
            }
        }
    }

    func testPhotoListingUsesExplicitComponentAndKeepsReturnedMetadata() throws {
        try withCamera({ fixture in
            fixture.photoComponent = 37
            fixture.photoReply.cameraResult.result = .success
            fixture.photoReply.captureInfos = [.with { $0.componentID = 37; $0.index = 8 }]
        }) {
            let photos = try $0.listPhotos(componentID: 37, photosRange: .sinceConnection).toBlocking(timeout: 3).single()
            XCTAssertEqual(photos.map(\.componentID), [37])
            XCTAssertEqual(photos.map(\.index), [8])
        }
        try withCamera({ _ in }) {
            XCTAssertThrowsError(try $0.listPhotos(componentID: 0, photosRange: .all).toBlocking(timeout: 3).single()) {
                XCTAssertEqual(($0 as? Camera.RuntimeCameraError)?.description, "Invalid camera component ID")
            }
        }
    }

    func testLegacyPhotoListingUsesTheOnlyAdvertisedComponentAndNeverGuesses() throws {
        let first = Mavsdk_Rpc_Camera_Information.with { $0.componentID = 37 }
        let second = Mavsdk_Rpc_Camera_Information.with { $0.componentID = 42 }
        try withCamera({ fixture in
            fixture.subscribeCameraListReplies = [.with { $0.cameraList.cameras = [first] }]
            fixture.photoComponent = 37
            fixture.photoReply.cameraResult.result = .success
        }) {
            XCTAssertEqual(try $0.listPhotos(photosRange: .all).toBlocking(timeout: 3).single(), [])
        }
        for choices in [[], [first, second]] {
            try withCamera({ fixture in
                fixture.subscribeCameraListReplies = [.with { $0.cameraList = .with { $0.cameras = choices } }]
            }) {
                XCTAssertThrowsError(try $0.listPhotos(photosRange: .all).toBlocking(timeout: 3).single()) {
                    XCTAssertEqual(($0 as? Camera.RuntimeCameraError)?.description, "Choose a camera component explicitly")
                }
            }
        }
    }

    func testUnresponsivePhotoMetadataUsesATransportDeadline() throws {
        try withCamera({ fixture in
            fixture.photoComponent = 37
            fixture.photoResponseDelay = .milliseconds(650)
            fixture.photoReply.cameraResult.result = .success
        }) { camera in
            XCTAssertThrowsError(try camera.listPhotos(componentID: 37, photosRange: .all,
                timeout: .milliseconds(150)).toBlocking(timeout: 3).single()) { error in
                let status = (error as? GRPCStatus) ?? (error as? GRPCStatusTransformable)?.makeGRPCStatus()
                XCTAssertEqual(status?.code, .deadlineExceeded)
            }
        }
    }

    func testPhotoListingRequiresAnExplicitServerResult() throws {
        try withCamera({ $0.photoComponent = 37 }) {
            XCTAssertThrowsError(try $0.listPhotos(componentID: 37, photosRange: .all).toBlocking(timeout: 3).single()) {
                XCTAssertEqual(($0 as? Camera.RuntimeCameraError)?.description, "Missing list photos result")
            }
        }
    }

    func testVideoMetadataPreservesIndependentComponentAndStreamIDs() throws {
        let first = Mavsdk_Rpc_Camera_VideoStreamInfo.with {
            $0.streamID = 3
            $0.settings.horizontalResolutionPix = 640
            $0.status = .UNRECOGNIZED(91)
            $0.spectrum = .UNRECOGNIZED(92)
        }
        var second = first
        second.streamID = 4
        try withCamera({ fixture in
            fixture.subscribeVideoStreamInfoReplies = [
                .with { $0.update = .with { $0.componentID = 23; $0.videoStreamInfo = first } },
                .with { $0.update = .with { $0.componentID = 23; $0.videoStreamInfo = second } },
                .with { $0.update = .with { $0.componentID = 42; $0.videoStreamInfo = first } }
            ]
        }) {
            let events = try $0.videoStreamInfoByComponent.toBlocking(timeout: 3).toArray()
            XCTAssertEqual(events.map(\.componentID), [23, 23, 42])
            XCTAssertEqual(events.map { $0.value.rpcVideoStreamInfo }, [first, second, first])
            XCTAssertEqual(events.map { $0.value.streamID }, [3, 4, 3])
            XCTAssertEqual(events.first?.value.status, .UNRECOGNIZED(91))
            XCTAssertEqual(events.first?.value.spectrum, .UNRECOGNIZED(92))
            XCTAssertNotEqual(events.first?.value, events.dropFirst().first?.value)
            XCTAssertEqual(try $0.videoStreamInfo.toBlocking(timeout: 3).toArray(), events.map(\.value))
        }
    }

    func testVideoMetadataRejectsMissingEnvelopeAndNestedValue() throws {
        for (reply, expected) in [(Mavsdk_Rpc_Camera_VideoStreamInfoResponse(), "Missing video metadata update"),
                                  (.with { $0.update = .init() }, "Missing video metadata")] {
            try withCamera({ $0.subscribeVideoStreamInfoReplies = [reply] }) {
                XCTAssertThrowsError(try $0.videoStreamInfoByComponent.toBlocking(timeout: 3).single()) {
                    XCTAssertEqual(($0 as? Camera.RuntimeCameraError)?.description, expected)
                }
            }
        }
    }

    func testLegacyVideoMetadataInitializerUsesUnspecifiedStreamID() {
        let settings = Camera.VideoStreamSettings(frameRateHz: 0, horizontalResolutionPix: 640,
            verticalResolutionPix: 480, bitRateBS: 0, rotationDeg: 0, uri: "", horizontalFovDeg: 0)
        let legacy = Camera.VideoStreamInfo(settings: settings, status: .notRunning, spectrum: .unknown)
        XCTAssertEqual(legacy.streamID, 0)
        XCTAssertEqual(Camera.VideoStreamInfo.translateFromRpc(legacy.rpcVideoStreamInfo), legacy)
    }

}
