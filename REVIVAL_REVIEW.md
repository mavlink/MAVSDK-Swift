# MAVSDK-Swift revival review branch
This branch is for source review. It does not assert full MAVSDK compatibility or replace an upstream release.

- SwiftPM pins the official MAVSDK core v4.4.0 Apple XCFramework by URL and SHA-256. The local development archive is not included.
- The demonstrated binary minimums are iOS 14 and macOS 15. This is a proposed deployment compatibility change for upstream review, not validation on the oldest supported OS.
- Recovered Swift bindings contain a mixture of reviewed v4.3.0 wire updates and legacy paths; the core archive is v4.4.0. The two core tags differ in two schema files: MissionRaw adds two notification RPCs not wrapped here, and TelemetryServer adds generator defaults without altering the existing field numbers and types. This does not imply full API parity. The existing legacy protocol submodule stays untouched as historical tooling/fixture input.
- Locally runnable suite: `swift test --enable-code-coverage`. Synthetic fixtures do not operate equipment. The watched read-only simulator validation and a public API compatibility decision are separate PR gates.
- No local logs, binary archives, derived data, credentials, or personal paths belong in this branch.
