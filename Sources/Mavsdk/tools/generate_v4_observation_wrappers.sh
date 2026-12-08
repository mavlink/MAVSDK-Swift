#!/usr/bin/env bash
# Regenerate the read-only Swift facade for two MAVSDK v4 services.
# Their templates preserve the Swift API, including payload and status checks.
set -euo pipefail

if [[ "$#" -lt 1 || "$#" -gt 2 || ( "$#" -eq 2 && "$2" != --check ) ]]; then
    echo "Usage: $0 PATH_TO_MAVSDK_PROTO_CHECKOUT [--check]" >&2
    exit 2
fi
proto="$(cd "$1" && pwd -P)"
pin=5c70fea5233b25db361107059cdeea80026cd98e # MAVSDK core v4.4.0 proto submodule
if [[ "$(git -C "$proto" rev-parse HEAD)" != "$pin" ]]; then
    echo "Expected MAVSDK-Proto at $pin" >&2
    exit 1
fi
if ! git -C "$proto" diff --quiet HEAD -- protos pb_plugins; then
    echo "Expected unmodified upstream proto and generator source files." >&2
    exit 1
fi
protoc_bin="$(command -v protoc)"
plugin="$(command -v protoc-gen-mavsdk)"
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
scratch="$(mktemp -d "${TMPDIR:-/tmp}/mavsdk-observers.XXXXXX")"
trap 'rm -rf "$scratch"' EXIT

for pair in 'component_metadata ComponentMetadata' 'log_streaming LogStreaming'; do
    read -r service wrapper <<< "$pair"
    "$protoc_bin" --plugin="protoc-gen-custom=$plugin" -I"$proto/protos" \
        --custom_out="$scratch" \
        --custom_opt="file_ext=swift,template_path=$root/templates,template_file=${service}_v4.swift.j2,output_file=$wrapper.swift" \
        "$proto/protos/$service/$service.proto"
    # The generator's template renderer strips the final newline.
    printf '\n' >> "$scratch/$wrapper.swift"
    if [[ "${2:-}" == --check ]]; then
        diff -u "$root/Generated/$wrapper.swift" "$scratch/$wrapper.swift"
    fi
done

if [[ "${2:-}" != --check ]]; then
    for wrapper in ComponentMetadata LogStreaming; do
        cp "$scratch/$wrapper.swift" "$root/Generated/$wrapper.swift"
    done
fi
