#!/usr/bin/env python3
"""Build independent, pinned v4 binary/JSON compatibility tests from reviewed cases."""
import argparse
import base64
import json
import re
import subprocess
from pathlib import Path

REV = "2d66477678d877ee5ff51c9e1eeab518a96dcd94"
SCHEMAS = {"camera", "core", "ftp", "info", "log_files", "log_streaming", "param", "component_metadata", "telemetry"}

a = argparse.ArgumentParser(description=__doc__)
a.add_argument("--protoc", type=Path, required=True)
a.add_argument("--schema-root", type=Path, required=True)
a.add_argument("--manifest", type=Path, required=True)
a.add_argument("--output", type=Path, required=True)
args = a.parse_args()
root = args.schema_root.resolve()
rev = subprocess.check_output(["git", "-C", str(root), "rev-parse", "HEAD"], text=True).strip()
if rev != REV:
    raise SystemExit("Schema revision does not match MAVSDK 4.3.0.")
subprocess.run(["git", "-C", str(root), "diff", "--exit-code", "HEAD", "--", "."], check=True, stdout=subprocess.DEVNULL)

tests = []
seen = set()
for case in json.loads(args.manifest.read_text()):
    domain, name, swift = case["domain"], case["message"], case["swift"]
    if domain not in SCHEMAS or not re.fullmatch(r"[A-Za-z][A-Za-z0-9]*", name) or not re.fullmatch(r"[A-Za-z][A-Za-z0-9_]*", swift):
        raise ValueError(f"Unexpected schema or message: {domain}.{name}")
    test = "test" + swift.removeprefix("Mavsdk_Rpc_").replace("_", "")
    suffix = case.get("name_suffix", "")
    if suffix and not re.fullmatch(r"[A-Za-z][A-Za-z0-9]*", suffix):
        raise ValueError(f"Unexpected test suffix: {suffix}")
    test += suffix
    if test in seen:
        raise ValueError(f"Duplicate test: {test}")
    seen.add(test)
    fixture = subprocess.run(
        [str(args.protoc.resolve()), "-I", str(root), f"--encode=mavsdk.rpc.{domain}.{name}", str(root / domain / f"{domain}.proto")],
        input=case["textproto"].encode(), stdout=subprocess.PIPE, check=True,
    ).stdout
    expected = json.dumps(case["json"], separators=(",", ":"), sort_keys=True, ensure_ascii=False)
    if '"#' in expected:
        raise ValueError("Expected JSON contains the Swift raw literal delimiter")
    b64 = base64.b64encode(fixture).decode()
    tests.append(f'''    func {test}() throws {{
        try verify({swift}.self, base64: "{b64}", expectedJSON: #"{expected}"#)
    }}''')

header = f"""// Generated with the independent protoc encoder at schema revision {REV}.
import Foundation
import SwiftProtobuf
import XCTest
@testable import Mavsdk

final class V4SchemaWireCorpusTests: XCTestCase {{
    private func verify<T: SwiftProtobuf.Message>(
        _ type: T.Type, base64: String, expectedJSON: String,
        file: StaticString = #filePath, line: UInt = #line
    ) throws {{
        let wire = try XCTUnwrap(Data(base64Encoded: base64), file: file, line: line)
        let expected = Data(expectedJSON.utf8)
        let decoded = try T(serializedData: wire)
        XCTAssertEqual(try decoded.serializedData(), wire, file: file, line: line)
        let actualObject = try JSONSerialization.jsonObject(with: decoded.jsonUTF8Data()) as? NSDictionary
        let expectedObject = try JSONSerialization.jsonObject(with: expected) as? NSDictionary
        XCTAssertNotNil(actualObject, file: file, line: line)
        XCTAssertEqual(actualObject, expectedObject, file: file, line: line)
        XCTAssertEqual(try T(jsonUTF8Data: expected).serializedData(), wire, file: file, line: line)
    }}
"""
args.output.write_text(header + "\n".join(tests) + "\n}\n")
