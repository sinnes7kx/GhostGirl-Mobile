"""Validate sampled motion evidence from the real first mission, not source poses.

Usage: python3 tests/check_motion_trace.py <capture directory>/motion
Only standard Python libraries required. No claim of human/device latency or
pixel-perfect foot contact: gait phase coupling is a separate, numeric check.
"""
import argparse
import csv
import math
import struct
from pathlib import Path


CELLS = 32  # hook_walk, see player/ghost_girl_sheets.gd


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory", type=Path)
    parser.add_argument("--stride", type=float, default=160.0,
                        help="authored first-room walk-cycle distance")
    args = parser.parse_args()
    with (args.directory / "trace.csv").open(newline="", encoding="utf-8") as file:
        rows = list(csv.DictReader(file))
    errors = []

    def check(ok, label):
        print(("PASS " if ok else "FAIL ") + label)
        if not ok:
            errors.append(label)

    check(20 < len(rows) <= 240, f"bounded motion capture: {len(rows)} samples")
    numeric = ("x", "y", "vx", "vy", "frame_progress")
    for row in rows:
        for key in numeric:
            row[key] = float(row[key])
        for key in ("simulation_tick", "frame", "hook_state"):
            row[key] = int(row[key])
        row["grounded"] = row["grounded"].lower() == "true"
    valid = all(all(math.isfinite(row[key]) for key in numeric)
                and 0 <= row["frame"] < 64 and 0 <= row["frame_progress"] <= 1
                for row in rows)
    check(valid, "finite trace and valid frame indices/progress")
    files_ok = True
    for i, row in enumerate(rows):
        if row["frame_file"] != f"frame_{i:04d}.png":
            files_ok = False
            break
        path = args.directory / row["frame_file"]
        if not path.is_file():
            files_ok = False
            break
        with path.open("rb") as f:
            header = f.read(24)
        if (len(header) != 24 or header[:8] != b"\x89PNG\r\n\x1a\n"
                or struct.unpack(">II", header[16:24]) != (320, 240)):
            files_ok = False
            break
    check(files_ok, "ordered trace rows map to real 320x240 PNG captures")
    check(all(b["simulation_tick"] - a["simulation_tick"] >= 3
              for a, b in zip(rows, rows[1:])), "monotonic sampled ticks, no duplicate ticks")
    expected = {"hook_walk_right", "hook_use_right", "object_carry_right",
                "object_throw_right", "hook_idle_right", "hook_swing_right",
                "hook_release_right", "hook_jump_right"}
    actual = {row["animation"] for row in rows}
    check(expected <= actual, "mission records all expected action states")
    walking = [row for row in rows if row["animation"] == "hook_walk_right"]
    check(bool(walking) and all(row["grounded"] for row in walking),
          "walking samples remain grounded")
    check(len({row["frame"] for row in walking}) >= 16,
          "smooth walking: at least sixteen different cells observed")
    stationary = [row for row in rows if abs(row["vx"]) < 0.1 and row["grounded"]
                  and row["animation"].startswith("object_")]
    check(bool(stationary) and all(row["animation"] != "object_carry_right" for row in stationary),
          "stationary carried-object pose does not walk")
    phase_errors = []
    for a, b in zip(rows, rows[1:]):
        if not (a["animation"] == b["animation"] == "hook_walk_right"
                and a["grounded"] and b["grounded"]
                and a["vx"] > 30 and b["vx"] > 30
                and b["simulation_tick"] - a["simulation_tick"] == 3):
            continue
        phase_delta = (b["frame"] - a["frame"]) % CELLS
        travel = abs(b["x"] - a["x"])
        phase_errors.append(abs(phase_delta * args.stride / CELLS - travel))
    worst = max(phase_errors, default=float("inf"))
    check(len(phase_errors) >= 8 and worst <= args.stride / CELLS + 0.05,
          f"distance-coupled walking: {len(phase_errors)} intervals, "
          f"max phase/travel difference {worst:.6f} world units")
    check(any(not row["grounded"] and row["animation"] == "hook_swing_right"
              for row in rows), "airborne swing pose observed")
    print(f"RESULT {len(errors)} failures")
    return int(bool(errors))


if __name__ == "__main__":
    raise SystemExit(main())
