#!/usr/bin/env python3
"""Copy locally installed old-layout raster art and audio into the new project.
Never removes source files or overwrites a different destination.
"""
import argparse
import shutil
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SUFFIXES = {".png", ".webp", ".jpg", ".jpeg", ".wav", ".ogg", ".mp3"}

def migrate(source: Path, check: bool = False) -> int:
    source = source.resolve()
    if source == ROOT.resolve():
        raise SystemExit("Source must be the old game directory, not the new project root.")
    if not (ROOT / "project.godot").is_file():
        raise SystemExit("Open the migrated checkout first; root project.godot is missing.")
    conflicts = []
    copied = unchanged = found = 0
    for folder in ("art", "audio"):
        start = source / folder
        if not start.is_dir() or start.is_symlink():
            continue
        for path in sorted(start.rglob("*")):
            if not path.is_file() or path.suffix.lower() not in SUFFIXES:
                continue
            if path.is_symlink() or not path.resolve().is_relative_to(start.resolve()):
                raise SystemExit(f"Unsafe source: {path}")
            dest = ROOT / folder / path.relative_to(start)
            if not dest.resolve().is_relative_to(ROOT.resolve()):
                raise SystemExit(f"Unsafe destination: {dest}")
            found += 1
            if dest.exists():
                if dest.is_file() and dest.read_bytes() == path.read_bytes():
                    unchanged += 1
                else:
                    conflicts.append(str(dest.relative_to(ROOT)))
                continue
            if not check:
                dest.parent.mkdir(parents=True, exist_ok=True)
                shutil.copy2(path, dest)
            copied += 1
    print(f"Found {found}; {'would copy' if check else 'copied'} {copied}; unchanged {unchanged}.")
    if not found:
        print("No legacy artwork found. Extract old packs into a temporary directory and pass --source <extracted>/game.")
    if conflicts:
        print("Conflicting files left untouched:\n" + "\n".join(conflicts))
    print("Source files were not deleted. Reimport Godot assets; do not copy .godot caches.")
    return int(bool(conflicts) or not found)

if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--source", type=Path, default=ROOT / "game")
    parser.add_argument("--check", action="store_true", help="report changes without copying")
    args = parser.parse_args()
    raise SystemExit(migrate(args.source, args.check))
