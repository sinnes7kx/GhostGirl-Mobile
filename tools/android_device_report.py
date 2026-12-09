#!/usr/bin/env python3
"""Read-only ADB snapshot for M04; does not install, launch or clear apps."""
import argparse
import datetime as dt
import json
from pathlib import Path
import re
import subprocess
import sys

PACKAGE = re.compile(r"[A-Za-z][A-Za-z0-9_]*(?:\.[A-Za-z][A-Za-z0-9_]*)+")


def run(args):
    p = subprocess.run(args, capture_output=True, text=True, timeout=30, check=False)
    if p.returncode:
        raise RuntimeError(f"ADB command failed (exit {p.returncode}): {' '.join(args[-2:])}")
    return p.stdout.strip()


def select_device(listing, serial=None):
    rows = [line.split() for line in listing.splitlines()[1:] if line.strip()]
    ready = [row[0] for row in rows if len(row) >= 2 and row[1] == "device"]
    if serial is not None:
        if serial not in ready:
            raise RuntimeError("Selected device is missing, offline or unauthorized.")
        return serial
    if len(ready) != 1:
        raise RuntimeError("Connect exactly one authorized device or use --serial.")
    return ready[0]


def collect(adb, package, serial=None, runner=run):
    if not PACKAGE.fullmatch(package):
        raise ValueError("Invalid Android package identifier.")
    serial = select_device(runner([adb, "devices"]), serial)
    prefix = [adb, "-s", serial, "shell"]

    def shell(*args):
        return runner(prefix + list(args))

    report = {"captured_utc": dt.datetime.now(dt.timezone.utc).isoformat(),
              "package": package, "device": {}, "errors": {}}
    fields = {"model": ("getprop", "ro.product.model"),
              "android_version": ("getprop", "ro.build.version.release"),
              "api_level": ("getprop", "ro.build.version.sdk"),
              "abi": ("getprop", "ro.product.cpu.abilist"),
              "display_size": ("wm", "size"), "display_density": ("wm", "density")}
    for key, command in fields.items():
        try:
            report["device"][key] = shell(*command)
        except (RuntimeError, subprocess.TimeoutExpired):
            report["errors"][key] = "Unavailable"
    try:
        paths = shell("pm", "path", package)
        report["installed"] = any(line.startswith("package:") for line in paths.splitlines())
    except (RuntimeError, subprocess.TimeoutExpired):
        report["installed"] = None
        report["errors"]["installed"] = "Package query failed"
    if report["installed"]:
        try:
            report["app_memory_snapshot"] = shell("dumpsys", "meminfo", package)
        except (RuntimeError, subprocess.TimeoutExpired):
            report["errors"]["app_memory_snapshot"] = "Unavailable"
    report["note"] = "Snapshot only, not a frame-time benchmark or proof of a physical-device playtest."
    return report


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--package", required=True, help="Android export package ID")
    parser.add_argument("--adb", default="adb", help="ADB executable or full path")
    parser.add_argument("--serial", help="Select a device when multiple are attached")
    parser.add_argument("--output", type=Path, default=Path("m04_android_report.json"))
    args = parser.parse_args()
    try:
        report = collect(args.adb, args.package, args.serial)
        with args.output.open("x", encoding="utf-8") as file:
            json.dump(report, file, indent=2, ensure_ascii=False)
            file.write("\n")
    except (OSError, RuntimeError, ValueError, subprocess.TimeoutExpired) as exc:
        print(f"Android report failed: {exc}", file=sys.stderr)
        return 1
    print(f"Saved {args.output}. Review before sharing.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
