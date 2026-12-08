#!/usr/bin/env python3
"""Run one local CI phase and sample only its subprocesses if it stalls."""
import os, signal, subprocess, sys, tempfile, time
from pathlib import Path

if len(sys.argv) < 4 or sys.argv[2] != "--":
    raise SystemExit("usage: capture-stalled-xctest.py SAMPLE_AFTER_SECONDS -- COMMAND ...")
delay = int(sys.argv[1])
if not 1 <= delay <= 1800:
    raise SystemExit("sample delay must be 1–1800 seconds")
command = sys.argv[3:]
process = subprocess.Popen(command, start_new_session=True)

def stop(_signal, _frame):
    try:
        os.killpg(process.pid, signal.SIGTERM)
    except ProcessLookupError:
        pass
    raise SystemExit(124)

signal.signal(signal.SIGTERM, stop)
signal.signal(signal.SIGINT, stop)
try:
    raise SystemExit(process.wait(timeout=delay))
except subprocess.TimeoutExpired:
    pass

table = subprocess.check_output(["ps", "-ax", "-o", "pid=,ppid=,comm="], text=True)
records = {}
for line in table.splitlines():
    cols = line.split(None, 2)
    if len(cols) == 3 and cols[0].isdigit() and cols[1].isdigit():
        records[int(cols[0])] = (int(cols[1]), Path(cols[2]).name)
scope = {process.pid}
while True:
    revised = scope | {pid for pid, (parent, _) in records.items() if parent in scope}
    if revised == scope:
        break
    scope = revised
print("Scoped stalled process tree (pid, parent pid, executable name):", flush=True)
for pid in sorted(scope):
    if pid in records:
        print(pid, *records[pid], flush=True)
tests = [pid for pid in sorted(scope) if records.get(pid, (0, ""))[1] == "xctest"]
targets = list(dict.fromkeys(tests + [records[pid][0] for pid in tests if records[pid][0] in scope]))[:4]
with tempfile.TemporaryDirectory() as temp:
    for pid in targets:
        report = Path(temp) / f"sample-{pid}.txt"
        try:
            audit = subprocess.run(["/usr/bin/sample", str(pid), "2", "-file", str(report)],
                                   timeout=8, capture_output=True)
        except subprocess.TimeoutExpired:
            print(f"Sample command exceeded eight seconds for pid {pid}", flush=True)
            continue
        if audit.returncode == 0 and report.exists():
            # Print only a limited top-of-stack excerpt, not image paths or command lines.
            lines = report.read_text(errors="replace").splitlines()
            start = next((i for i, line in enumerate(lines) if line.strip() == "Call graph:"), None)
            if start is not None:
                print(f"Scoped stack excerpt for pid {pid} ({records[pid][1]})", flush=True)
                print("\n".join(lines[start:start + 80]), flush=True)
        else:
            print(f"No stack sample available for pid {pid}", flush=True)
raise SystemExit(process.wait())
