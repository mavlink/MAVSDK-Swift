#!/usr/bin/env python3
"""Fail if a packaged XCFramework needs a newer OS than SwiftPM declares."""
import argparse
import json
import plistlib
import re
import subprocess
from pathlib import Path

def run(*args):
    return subprocess.check_output(args, text=True).strip()

def version(value):
    result = tuple(int(x) for x in value.split("."))
    return result + (0,) * (3 - len(result))

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("manifest_json", type=Path)
    parser.add_argument("framework", type=Path)
    args = parser.parse_args()
    package = json.loads(args.manifest_json.read_text())
    supported = {p["name"]: p["version"] for p in package.get("platforms", [])}
    bundle = args.framework
    descriptor = plistlib.loads((bundle / "Info.plist").read_bytes())
    libraries = descriptor["AvailableLibraries"]
    expected_slices = {
        ("ios", None): {"arm64"},
        ("ios", "simulator"): {"arm64", "x86_64"},
        ("macos", None): {"arm64", "x86_64"},
    }
    actual_slices = {}
    for library in libraries:
        key = (library["SupportedPlatform"].lower(), library.get("SupportedPlatformVariant"))
        if key in actual_slices:
            raise ValueError(f"Duplicate XCFramework slice: {key}")
        architectures = library["SupportedArchitectures"]
        if len(set(architectures)) != len(architectures):
            raise ValueError(f"Duplicate architectures: {key}")
        actual_slices[key] = set(architectures)
    if actual_slices != expected_slices:
        raise ValueError(f"Missing or unexpected XCFramework slices: {actual_slices!r}")
    failures = 0
    for library in libraries:
        ident = library["LibraryIdentifier"]
        target = library["SupportedPlatform"].lower()
        variant = library.get("SupportedPlatformVariant")
        actual_platform = "IOSSIMULATOR" if (target, variant) == ("ios", "simulator") else target.upper()
        path = bundle / ident / library["LibraryPath"]
        binary = path / path.stem if path.suffix == ".framework" else path
        archs = run("xcrun", "lipo", "-archs", str(binary)).split()
        if set(archs) != set(library["SupportedArchitectures"]):
            raise ValueError(f"{ident}: unexpected Mach-O architectures: {archs}")
        for arch in archs:
            load_commands = run("xcrun", "vtool", "-arch", arch, "-show-build", str(binary))
            build_versions = re.findall(r"(?m)^\s*platform\s+(\S+)\s*$\n\s*minos\s+(\S+)", load_commands)
            if len(build_versions) != 1:
                raise ValueError(f"{ident}/{arch}: missing or ambiguous deployment version")
            platform, floor = build_versions[0]
            declared = supported.get(target)
            expected = declared
            # Xcode synthesizes 14.0 even for an arm64 simulator build requested
            # at 13.0. This does not raise the iOS device or Intel simulator floor.
            if actual_platform == "IOSSIMULATOR" and arch == "arm64" and declared and version(declared) < version("14.0"):
                expected = "14.0"
            matches = platform.upper() == actual_platform and expected is not None and version(floor) <= version(expected)
            print(f"{ident}/{arch}: Mach-O {platform} {floor}; SwiftPM {declared or 'unspecified'}; effective max {expected}; {'PASS' if matches else 'FAIL'}")
            failures += not matches
    raise SystemExit(1 if failures else 0)

if __name__ == "__main__":
    main()
