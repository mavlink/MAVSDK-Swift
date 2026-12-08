# MAVSDK-Swift

MAVSDK-Swift provides Swift APIs for MAVLink-compatible systems. Your application calls Swift plugins such as `Core`, `Telemetry`, and `Camera`; those plugins speak gRPC to `mavsdk_server`, which handles MAVLink. Start with an isolated software-in-the-loop (SITL) simulator and read-only telemetry.

This branch updates the embedded backend to [MAVSDK v4.4.0](https://github.com/mavlink/MAVSDK/releases/tag/v4.4.0). The Swift package version and the native backend version are independent. This review branch is not a published upstream Swift release.

## Requirements

| Component | Requirement |
| --- | --- |
| SwiftPM | The package manifest declares Swift tools 5.9. Use an Xcode toolchain that supports your deployment target. |
| Apple deployment targets | iOS 15 or later, macOS 15 or later |
| Embedded backend | A checksum-pinned Apple XCFramework fetched by SwiftPM; no local framework build is needed |
| Tests | macOS with Xcode command-line tools; Python 3.9 or later for the full line-coverage gate |

The package's iOS 15 minimum is intentional even though the native archive's iOS slices declare iOS 14. An iOS 15 device build is a compile-and-link check, not proof that the app ran on a physical iOS 15 device. The manifest does not advertise Linux, Windows, tvOS, watchOS, or visionOS support for this Apple-binary integration.

## Install and pin

**Xcode:** Choose **File → Add Package Dependencies**, enter the repository URL, and select the Swift release you intend to use. To try this candidate, use the review fork URL shown below and select a specific commit. Add the **Mavsdk** product to your app target.

**SwiftPM:** This manifest example is for reviewing the candidate from the fork. The branch follows ongoing validation; for reproducible application builds replace `branch:` with `revision:` and the full commit SHA you verified. When an upstream Swift tag containing this work exists, use the upstream repository and that Swift tag, not the native v4.4.0 tag.

```swift
dependencies: [
    .package(
        url: "https://github.com/unipheas/MAVSDK-Swift.git",
        branch: "review/swift-v4.4.0-revival"
    ),
    .package(url: "https://github.com/ReactiveX/RxSwift.git", from: "6.5.0")
],
targets: [
    .target(name: "MyApp", dependencies: [
        .product(name: "Mavsdk", package: "MAVSDK-Swift"),
        .product(name: "RxSwift", package: "RxSwift")
    ])
]
```

Commit your app’s own `Package.resolved` so your team and CI use the same dependency versions. The lockfile in this SDK records versions for SDK development and CI; SwiftPM resolves dependencies for the consuming app and does not use the SDK’s lockfile to pin that app’s versions. See [SwiftPM’s dependency resolution documentation](https://docs.swift.org/package-manager/PackageDescription/PackageDescription.html#package-dependency).

`Mavsdk` supplies the Swift plugins and already depends on the backend wrapper. Add the `MavsdkServer` product explicitly only if your own code imports `MavsdkServer` to manage the backend directly. Most apps do not need the raw `mavsdk_server` product.

## Read telemetry from a simulator

There are two independent connections:

- **MAVLink:** the simulator sends MAVLink datagrams to the embedded backend. In the example, the listener is `udpin://127.0.0.1:14540`. If the simulator runs in a VM or container, its loopback address is not the Mac loopback address; configure a local-only forwarding arrangement or use an independently managed backend.
- **gRPC:** the Swift code connects to the backend. `Drone.connect(systemAddress:)` manages that local gRPC endpoint for you. Completing the Swift setup does not by itself prove that fresh simulator data is available.

Start the simulator on an isolated test machine, keep it disarmed, and keep the session object alive while you read data:

```swift
import Mavsdk
import RxSwift

final class SimulatorTelemetrySession {
    private let drone = Drone()
    private var subscriptions = DisposeBag()

    func start() {
        drone.connect(systemAddress: "udpin://127.0.0.1:14540")
            .andThen(Observable.deferred { [drone] in drone.telemetry.position })
            .timeout(.seconds(15), scheduler: MainScheduler.instance)
            .observe(on: MainScheduler.instance)
            .subscribe(
                onNext: { position in
                    print(position.latitudeDeg, position.longitudeDeg)
                },
                onError: { error in
                    print("Telemetry stopped:", error)
                }
            )
            .disposed(by: subscriptions)
    }

    func stop() {
        subscriptions = DisposeBag()
        drone.disconnect()
    }
}
```

Call `stop()` before starting another session. Treat a timeout or a disconnect as stale data; do not keep presenting the last position as current. In this example, the timeout also applies to delays *between* samples.

If you already run a local backend, use `drone.connect(mavsdkServerAddress: "127.0.0.1", mavsdkServerPort: 50051)` in place of the embedded connection call. The generated client uses insecure gRPC. Keep the backend on a trusted local interface or network; do not expose the port directly to the public internet. Starting a backend and connecting to a backend are separate operations; if you manage the backend yourself, you also own its shutdown.

## Migrating to the v4 backend

The source-compatibility comparison against [MAVSDK-Swift 1.2.0](https://github.com/mavlink/MAVSDK-Swift/releases/tag/1.2.0) checks public Swift signatures, not native routing or hardware behavior. In particular:

- `MavsdkServer.run(...)` returns a **Bool**, not a port. If managing the server directly, check that result before calling `getPort()`.
- Some camera and gimbal RPCs now require component identifiers. Use the explicit component overload for a nondefault camera. Use the appropriate addressed gimbal overload instead of an older ID-less control API.
- `Info.getFlightInformation()` still returns a one-shot `Single`; with the v4 backend it waits for the first report with a timeout. Use `flightInformation()` when you want the stream.
- `Geofence.downloadGeofence()` is read-only. It distinguishes a valid empty response from a missing result.
- An upstream-retired method can still compile and then return `LegacyRPCUnavailable`. Some older methods with incompatible request layouts return `IncompatibleV4WireAPI` instead of sending a different operation. Treat both as explicit capability limits. Do not substitute similarly named APIs with different meanings.

### Legacy endpoint limits

| Affected group | What to expect with the v4.4 backend |
| --- | --- |
| Action maximum-speed getter and setter | The current-speed setter is not a replacement for a maximum-speed limit. |
| Camera prepare and camera-attitude telemetry | Use v4 camera inventory and component addressing. Aircraft attitude does not substitute for camera orientation. |
| Component information float-parameter routes | Check the applicable metadata and parameter APIs before migrating. |
| FTP own component ID, reset and root-directory setters | No equivalent legacy route. Do not assume a successful no-op. |
| Gimbal mode, pitch/yaw and pitch/yaw rate | Positive gimbal IDs are required where addressed operations are available; older ID-less calls are not equivalent. |
| Legacy region-of-interest and shell adapters | Incompatible v4 wire contracts fail explicitly rather than sending or interpreting a different operation. |

The older Swift methods remain callable where exposed, but return an explicit error when the native endpoint or wire contract is incompatible. Not all native v4.4.0 APIs have Swift wrappers.

## Build and verify

From a clean checkout with the selected Xcode toolchain:

```sh
swift --version
swift package resolve
swift test --force-resolved-versions --enable-code-coverage
swift test --force-resolved-versions -c release
```

For the same checks used by GitHub Actions, without contacting a vehicle, run `bash verification-tools/verify-apple-candidate.sh`. It runs Debug and Release tests, enforces coverage, and checks the architecture and deployment floor of each Apple binary slice. The simulator smoke test is separate.

The first build downloads dependencies and a large native archive. Keep SwiftPM's checksum verification enabled. Do not replace the published framework or add local linker overrides when validating the release candidate.

To enforce the 75% executable-line threshold for the Swift SDK on macOS, use the verification script above. It resolves the Debug test product and exports the LLVM coverage summary before running the Release tests. If you already have a summary generated with `xcrun llvm-cov export -summary-only`, run the gate directly:

```sh
python3 verification-tools/coverage_gate.py /path/to/coverage-summary.json
```

The gate counts both generated and handwritten executable lines in `Mavsdk` and `MavsdkServer`. It does not measure C++ inside the binary or feature parity. Check public source compatibility separately against the 1.2.0 baseline:

```sh
swift package diagnose-api-breaking-changes 7ddd47ce306a64232556e78bb629a615454bcf4b --targets Mavsdk MavsdkServer
```

For an Apple-platform integration check, add the candidate package to a minimal app and build both an iOS Simulator destination and a generic iOS Release destination at the declared iOS minimum. For a runtime smoke check, pin the same candidate on a Mac, use an isolated disarmed PX4 SITL instance, and verify multiple finite position and attitude samples and a disarmed report through the native backend. A successful app build, a passive simulator smoke test, and a physical-device test are different evidence; don't report one as another.

### Troubleshooting

| Symptom | First check |
| --- | --- |
| SwiftPM cannot fetch the framework | Confirm that GitHub Release downloads are reachable and that your checkout has the expected archive URL and checksum. Never bypass the checksum. |
| The embedded backend starts but telemetry does not arrive | Confirm that the simulator is sending to the right UDP port on the Mac. A working local gRPC connection alone does not prove MAVLink packets arrived. |
| An existing method fails with an explicit compatibility error | Check [Legacy endpoint limits](#legacy-endpoint-limits) before changing callers. |
| A build complains about the deployment target | Check both the app target and selected toolchain against the package minimums, then rebuild without framework overrides. |

## Regenerating the read-only v4 wrappers

The Swift `ComponentMetadata` and `LogStreaming` facades are generated from the
MAVSDK v4.4.0 protocol snapshot. They use Swift-specific templates to
keep the existing Rx API, stream cancellation, and missing-payload checks.
The templates intentionally expose only the supported observation operations.

With `protoc` available, check out
[MAVSDK-Proto at the v4.4.0 pin](https://github.com/mavlink/MAVSDK-Proto/tree/5c70fea5233b25db361107059cdeea80026cd98e)
and install its `pb_plugins` package into an isolated Python environment:
```sh
python -m pip install /path/to/MAVSDK-Proto/pb_plugins
bash Sources/Mavsdk/tools/generate_v4_observation_wrappers.sh /path/to/MAVSDK-Proto --check
```

Omit `--check` to regenerate just these two wrappers. This command does not
regenerate the other Swift bindings.

## Contribute

File an issue or open a focused pull request with the Swift revision, native release, simulator or hardware context, and a redacted reproduction. Prefer small protocol fixtures with asserted request/response fields over tests that only cover generated lines. Keep downloaded binaries, local logs, and derived build data out of commits.

Before regenerating code, review the protocol inputs. The legacy `Sources/Mavsdk/proto` submodule and generation scripts are not on their own a reproducible v4.4.0 rebuild. Do not overwrite the reviewed v4 adapters with unreviewed legacy-generated output.

See [the project license](LICENSE.md), [RxSwift](https://github.com/ReactiveX/RxSwift), and [upstream MAVSDK documentation](https://mavsdk.mavlink.io/main/en/) for additional background.
