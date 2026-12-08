# MAVSDK-Swift revival review branch
This branch is for source review. It does not assert full MAVSDK compatibility or replace an upstream release.

- SwiftPM pins the official MAVSDK core v4.4.0 Apple XCFramework by URL and SHA-256. The local development archive is not included.
- The supported consumer build minimums are iOS 15 and macOS 15. The bundled native framework itself carries iOS 14 and macOS 15 Mach-O minimums; Xcode 27.2 rejects iOS 14 consumers. A Release arm64 iOS 15 consumer builds and links, but older runtime versions have not been exercised on a physical device.
- Recovered Swift bindings contain a mixture of reviewed v4.3.0 wire updates and legacy paths; the core archive is v4.4.0. The two core tags differ in two schema files: MissionRaw adds two notification RPCs not wrapped here, and TelemetryServer adds generator defaults without altering the existing field numbers and types. This does not imply full API parity. The existing legacy protocol submodule stays untouched as historical tooling/fixture input.
- Locally runnable suite: `swift test --enable-code-coverage`. Synthetic fixtures do not operate equipment. The watched read-only simulator validation and a public API compatibility decision are separate PR gates.
- No local logs, binary archives, derived data, credentials, or personal paths belong in this branch.

- Camera component-addressed GetSetting, SetSetting, SetMode, and StartPhotoInterval use the v4 field layout. Existing convenience overloads use the standard primary-camera component ID (100); use the explicit overload for another camera. These calls have offline wire and loopback gRPC tests, not physical camera tests.

- Legacy `setRateAttitude` now calls the v4 quaternion rate RPC (same MAVLink stream as in v1.4.17); Euler has its own separate v4 overload. Removed camera-attitude and maximum-speed routes are not replaced by aircraft-attitude or current-speed substitutes.

- Capture, recording, streaming, and storage requests now include v4 camera component identifiers; operations needing stream or storage IDs also have explicit overloads. Legacy convenience calls still target the standard primary camera. Validation used a loopback test double only; no capture, recording, or storage modification was sent to hardware.
- Geofence uploads now use the nested v4 `GeofenceData` envelope and preserve inclusion/exclusion types for polygons and circles. An empty upload cannot impersonate a clear operation. The boundary encoding was tested entirely offline and against a loopback fixture.
- Gimbal status uses the native `SubscribeControlStatus` stream and retains the source gimbal ID. This is observation only, not verification of gimbal control.
- Timestamp and supplemental fixed-wing telemetry-server fields use the native v4 wire schema. Absent fields retain ordinary protobuf defaults; explicit NaN remains distinct.

## Remaining compatibility gates

The still-referenced legacy paths with no corresponding endpoint in the official v4.4 Apple binary are grouped below. Absence is an endpoint comparison, not a hardware diagnosis. Do not replace a removed call with a similarly named operation with different semantics.

| Legacy APIs | Migration or release restriction to resolve |
| --- | --- |
| Action maximum-speed getter and setter | The native current-speed setter is not a maximum-speed setting and is not a substitute. |
| Camera prepare | v4 discovers cameras and addresses operations by component ID. Legacy indexes 0–5 select a component for this Swift client's convenience commands, not global server state. Legacy prepare still requires an older server; use camera inventory for v4 discovery. |
| Client and server ComponentInformation float-parameter paths | Confirm which discovery/metadata and parameter APIs cover the intended behavior before migration. |
| FTP own component ID, reset, and root-directory setters | Require explicit migration or deprecation instead of a silent no-op. |
| Gimbal mode, pitch/yaw, and pitch/yaw rate | Version 4 uses separately addressed gimbals and changed command semantics. Not verified by the status-stream migration. |
| Telemetry camera attitude rate and camera quaternion/Euler streams | Do not substitute aircraft attitude for camera orientation. |

A full release sign-off also requires addressing applicable payload mismatches, deciding the supported legacy API surface, and validating the final candidate rather than treating test coverage as proof of upstream parity.

### Retired endpoints

For the 16 retained legacy API entry points listed above, the SDK now treats an explicit gRPC `UNIMPLEMENTED` response as `LegacyRPCUnavailable`, with the API name and migration guidance. The methods are deprecated, not silently forwarded to different hardware operations. Compatible older external servers still get the original wire calls. Transport failures, timeouts, permission errors, and legacy server operation results retain their original meaning. The test suite checks each API against an inert loopback server with the routes absent.

FTP download requests can opt into the v4 burst flag. The old overload retains the normal-transfer default. A missing result or progress payload is treated as an error instead of inventing progress.

### Changed wire contracts

Gimbal control acquisition and release require a positive gimbal ID in v4. The deprecated ID-less Swift methods fail locally rather than transmitting the native all-gimbals selector. The legacy region-of-interest and shell adapters are fail-closed: their old packet/response layouts are not silently sent to or interpreted as v4. These methods throw `IncompatibleV4WireAPI`; the branch does not claim equivalent support. All coverage for these safeguards is local and synthetic.

- The v4 geofence readback is available separately from upload and clear. It preserves polygons, circles, and fence types, and distinguishes a valid empty set from a missing reply. Its wire bytes were checked against a native descriptor and the RPC against an inert loopback fixture; no hardware was contacted.

### Published Swift API baseline

The published Swift baseline is [1.2.0](https://github.com/mavlink/MAVSDK-Swift/releases/tag/1.2.0), commit `7ddd47ce306a64232556e78bb629a615454bcf4b`. Verify public source compatibility with:

```sh
swift package diagnose-api-breaking-changes 7ddd47ce306a64232556e78bb629a615454bcf4b --targets Mavsdk MavsdkServer
```

Legacy initializer overloads and the one-shot flight-information signature are preserved. The one-shot API reads the first v4 report, with a deadline. New native result numbers retain the legacy enum’s exhaustive-switch shape while exposing named constants and round-tripping the raw values. This source API gate does not certify ABI interchangeability, minimum OS support on earlier toolchains, or runtime parity for retired native endpoints.
