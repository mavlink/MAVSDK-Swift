#!/usr/bin/env bash
# Run the published-binary Swift SDK checks without contacting any vehicle.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
cd "$ROOT"
SCRATCH="$(mktemp -d "${TMPDIR:-/tmp}/mavsdk-validation.XXXXXX")"
trap 'rm -rf "$SCRATCH"' EXIT
args=(--jobs "${MAVSDK_SWIFT_JOBS:-4}")
if [[ -n "${MAVSDK_SWIFTPM_CACHE_PATH:-}" ]]; then
    args+=(--cache-path "$MAVSDK_SWIFTPM_CACHE_PATH")
fi

swift --version
swift test "${args[@]}" --force-resolved-versions --enable-code-coverage
bin="$(swift build "${args[@]}" --show-bin-path -c debug)"
xcrun llvm-cov export -summary-only \
    "$bin/MavsdkTests.xctest/Contents/MacOS/MavsdkTests" \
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
swift test "${args[@]}" --force-resolved-versions -c release
git diff --exit-code -- Package.resolved
