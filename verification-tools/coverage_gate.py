#!/usr/bin/env python3
"""Report the full MAVSDK Swift executable-line coverage and its acceptance gate."""
import argparse
import json
import subprocess
from collections import defaultdict
from pathlib import Path

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("report", type=Path, help="LLVM coverage JSON from the full MavsdkTests bundle")
parser.add_argument("--root", type=Path, default=Path.cwd(), help="Swift package root")
parser.add_argument("--package-description", type=Path, help="Optional saved swift package describe --type json output")
parser.add_argument("--report-only", action="store_true", help="Report without enforcing 75%%")
args = parser.parse_args()

sources = args.root.resolve() / "Sources"
domains = {"Mavsdk", "MavsdkServer"}
sections = defaultdict(lambda: [0, 0])
seen = set()

for row in json.loads(args.report.read_text())["data"]:
    for item in row["files"]:
        name = Path(item["filename"]).resolve()
        if not name.is_relative_to(sources):
            continue
        parts = name.relative_to(sources).parts
        if not parts or parts[0] not in domains:
            continue
        if name in seen:
            raise SystemExit(f"Duplicate source in report: {name}")
        seen.add(name)
        group = "generated" if "Generated" in parts else "handwritten"
        line = item["summary"]["lines"]
        sections[group][0] += line["covered"]
        sections[group][1] += line["count"]

if not sections["generated"][1] or not sections["handwritten"][1]:
    raise SystemExit("Incomplete report: expected both handwritten and generated SDK code.")

manifest = json.loads(args.package_description.read_text() if args.package_description else
                      subprocess.check_output(["swift", "package", "describe", "--type", "json"],
                                              cwd=args.root, text=True))
targets = {t["name"]: t for t in manifest["targets"] if t["name"] in domains}
if set(targets) != domains:
    raise SystemExit("Package description is missing an SDK target.")
expected = {(args.root / t["path"] / file).resolve()
            for t in targets.values() for file in t["sources"] if file.endswith(".swift")}
if seen != expected:
    names = lambda paths: ", ".join(str(p.relative_to(sources.parent)) for p in sorted(paths))
    raise SystemExit(f"Coverage differs from compiled Swift sources. Missing: [{names(expected - seen)}]; "
                     f"unexpected: [{names(seen - expected)}].")

for group, (hit, count) in sorted(sections.items()):
    print(f"{group}: {hit}/{count} ({hit/count:.2%})")
covered = sum(section[0] for section in sections.values())
total = sum(section[1] for section in sections.values())
required = (3 * total + 3) // 4
print(f"full SDK: {covered}/{total} ({covered/total:.2%}); gap to 75%: {max(0, required - covered)} lines")
if not args.report_only and covered < required:
    raise SystemExit(1)
