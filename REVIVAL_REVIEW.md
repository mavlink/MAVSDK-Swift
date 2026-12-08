# MAVSDK-Swift revival review branch
This branch is for source review. It does not assert full MAVSDK compatibility or replace an upstream release.

- SwiftPM pins the official MAVSDK core v4.4.0 Apple XCFramework by URL and SHA-256. The local development archive is not included.
- The supported consumer build minimums are iOS 15 and macOS 15. The bundled native framework itself carries iOS 14 and macOS 15 Mach-O minimums; Xcode 27.2 rejects iOS 14 consumers. A Release arm64 iOS 15 consumer builds and links, but older runtime versions have not been exercised on a physical device.
- Recovered Swift bindings contain a mixture of reviewed v4.3.0 wire updates and legacy paths; the core archive is v4.4.0. The two core tags differ in two schema files: MissionRaw adds two notification RPCs not wrapped here, and TelemetryServer adds generator defaults without altering the existing field numbers and types. This does not imply full API parity. The existing legacy protocol submodule stays untouched as historical tooling/fixture input.
- Locally runnable suite: `swift test --enable-code-coverage`. Synthetic fixtures do not operate equipment. The watched read-only simulator validation and a public API compatibility decision are separate PR gates.
- No local logs, binary archives, derived data, credentials, or personal paths belong in this branch.

- Camera component-addressed GetSetting, SetSetting, SetMode, and StartPhotoInterval use the v4 field layout. Existing convenience overloads use the standard primary-camera component ID (100); use the explicit overload for another camera. These calls have offline wire and loopback gRPC tests, not physical camera tests.

- Legacy `setRateAttitude` now calls the v4 quaternion rate RPC (same MAVLink stream as in v1.4.17); Euler has its own separate v4 overload. Removed camera-attitude and maximum-speed routes are not replaced by aircraft-attitude or current-speed substitutes.
