#!/usr/bin/env bash
# Run the published-binary Swift SDK checks without contacting any vehicle.
set -euo pipefail

phase="${1:-all}"
if [[ "$#" -gt 1 || ( "$phase" != all && "$phase" != debug && "$phase" != release ) ]]; then
    echo "Usage: $0 [all|debug|release]" >&2
    exit 2
fi

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
cd "$ROOT"
SCRATCH="$(mktemp -d "${TMPDIR:-/tmp}/mavsdk-validation.XXXXXX")"
trap 'rm -rf "$SCRATCH"' EXIT
args=(--jobs "${MAVSDK_SWIFT_JOBS:-4}")
if [[ -n "${MAVSDK_SWIFTPM_CACHE_PATH:-}" ]]; then
    args+=(--cache-path "$MAVSDK_SWIFTPM_CACHE_PATH")
fi

swift --version
if [[ "$phase" != release ]]; then
    swift test "${args[@]}" --force-resolved-versions --enable-code-coverage
    bin="$(swift build "${args[@]}" --show-bin-path -c debug)"
    # The SwiftPM build systems name the test product differently. Resolve it
    # from the selected Debug bin directory rather than assuming one layout.
    test_binary=
    for name in MavsdkPackageTests MavsdkTests; do
        candidate="$bin/$name.xctest/Contents/MacOS/$name"
        if [[ -f "$candidate" ]]; then
            if [[ -n "$test_binary" ]]; then
                echo "Found multiple test products in $bin; use a clean build directory." >&2
                exit 1
            fi
            test_binary="$candidate"
        fi
    done
    if [[ -z "$test_binary" ]]; then
        echo "No MAVSDK test product found in $bin." >&2
        exit 1
    fi
    echo "Exporting coverage from $(basename "$test_binary")"
    xcrun llvm-cov export -summary-only "$test_binary" \
        -instr-profile "$bin/codecov/default.profdata" > "$SCRATCH/coverage.json"
    swift package describe --type json > "$SCRATCH/package.json"
    python3 verification-tools/coverage_gate.py "$SCRATCH/coverage.json" \
        --package-description "$SCRATCH/package.json"

    framework="$(find .build/artifacts -type d -name mavsdk_server.xcframework -print)"
    if [[ ! -d "$framework" ]]; then
        echo 'Expected exactly one resolved MAVSDK XCFramework in the default build directory.' >&2
        exit 1
    fi
    python3 verification-tools/check-binary-deployment-targets.py "$SCRATCH/package.json" "$framework"
fi
if [[ "$phase" != debug ]]; then
    # Separate the optimized build from XCTest execution. Use the native
    # XCTest harness directly so CI can show the last case even on a timeout.
    swift build "${args[@]}" --force-resolved-versions --build-tests -c release
    release_bin="$(swift build "${args[@]}" --show-bin-path -c release)"
    found_release_tests=0
    for bundle in "$release_bin"/*.xctest; do
        [[ -d "$bundle" ]] || continue
        found_release_tests=1
        echo "Running optimized XCTest bundle: $(basename "$bundle")"
        NSUnbufferedIO=YES xcrun xctest "$bundle"
    done
    if [[ "$found_release_tests" -ne 1 ]]; then
        echo "No optimized XCTest bundle found in $release_bin." >&2
        exit 1
    fi
fi
git diff --exit-code -- Package.resolved
