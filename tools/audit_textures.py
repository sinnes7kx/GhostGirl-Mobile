"""Report exact missing, modified, or stale-import asset sources.

Read-only by default. Optional Godot reimport; a cache rebuild moves the
generated .godot directory to a sibling backup, never deletes user:// saves.
"""
import argparse
import hashlib
import json
from pathlib import Path
import re
import subprocess
from datetime import datetime

ROOT = Path(__file__).resolve().parents[1]
BASELINE = ROOT / "tests/raster_asset_baseline.json"


def audit(root, assets):
    problems = []
    for name, expected in assets.items():
        path = root / name
        current = root
        for part in Path(name).parts:
            if not current.is_dir() or part not in {p.name for p in current.iterdir()}:
                problems.append(f"MISSING: {name}")
                break
            current = current / part
        else:
            if not path.is_file():
                problems.append(f"NOT A FILE: {name}")
                continue
            data = path.read_bytes()
            # Git blob object ID (SHA-1) is an identity check, not a signature.
            actual = hashlib.sha1(b"blob " + str(len(data)).encode() + b"\0" + data).hexdigest()
            if actual != expected:
                problems.append(f"CHANGED: {name} (expected {expected}, found {actual})")
            sidecar = Path(str(path) + ".import")
            if sidecar.exists():
                source = re.search(r'^source_file="([^"]+)"', sidecar.read_text(encoding="utf-8"), re.M)
                if source is None or source.group(1) != "res://" + name:
                    problems.append(f"IMPORT SOURCE MISMATCH: {name}.import")
    return problems


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", help="Path to Godot 4.5.1 executable; reimport after successful source audit")
    parser.add_argument("--rebuild-cache", action="store_true", help="With --godot, move generated .godot cache to a sibling backup first; close Godot before running")
    args = parser.parse_args()
    if args.rebuild_cache and not args.godot:
        parser.error("--rebuild-cache requires --godot")
    assets = json.loads(BASELINE.read_text(encoding="utf-8"))
    problems = audit(ROOT, assets)
    if problems:
        print("\n".join(problems))
        print("Source audit failed. Restore/review the listed original files; no files changed.")
        return 1
    print(f"PASS: {len(assets)} source assets match the reviewed Git baseline.")
    if not args.godot:
        return 0
    exe = Path(args.godot).expanduser().resolve()
    if not exe.is_file():
        parser.error("Godot executable not found")
    if args.rebuild_cache:
        cache = ROOT / ".godot"
        if cache.exists():
            if cache.is_symlink() or not cache.is_dir():
                parser.error("Unexpected .godot path; refusing to move it")
            backup = ROOT.parent / (ROOT.name + "-godot-cache-" + datetime.now().strftime("%Y%m%d-%H%M%S-%f"))
            cache.rename(backup)
            print("Generated cache backed up to:", backup)
    result = subprocess.run([str(exe), "--headless", "--editor", "--path", str(ROOT), "--import", "--quit"], stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, errors="replace", timeout=300)
    print(result.stdout)
    if result.returncode or re.search(r"SCRIPT ERROR:|(^|\s)ERROR:", result.stdout, re.M):
        print("Import reported errors. See the exact paths above; no source files were replaced.")
        return 1
    print("PASS: Godot import completed without reported errors.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
