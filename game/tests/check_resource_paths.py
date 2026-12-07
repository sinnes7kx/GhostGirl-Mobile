"""Check literal scene dependencies before opening the Godot editor.
Run from any directory: python game/tests/check_resource_paths.py
This is a filesystem check, not a Godot import or runtime test.
"""
from pathlib import Path
import re
import sys

root = Path(__file__).resolve().parents[1]
scenes = sorted((root / "rooms").glob("*.tscn"))
expected = {
    "weighed_door", "lantern_bride", "checkerboard_sacristy",
    "second_hand", "moon_lock", "long_chain", "falling_weight",
    "wandering_anchor", "hall_of_reflections", "moonwoven_passage", "borrowed_light", "ancient_reliquary", "seamstress", "daily_moon_circuit",
}
errors = []
found = {scene.stem for scene in scenes}
for name in sorted(expected - found):
    errors.append(f"Missing room: {name}.tscn")
count = 0
for scene in scenes:
    content = scene.read_text(encoding="utf-8")
    # Optional painting overrides are loaded lazily, never ext_resources.
    # A missing optional asset is allowed only if its path has no other use.
    optional = set(re.findall(r'^preferred_painting = "res://([^"]+)"        count += 1
        candidate = root / resource
        if resource in optional and not candidate.exists() and content.count('"res://' + resource + '"') == 1:
            print(f"{scene.name}: optional painting not installed: {resource}")
            continue
        # Check exact case, including on Windows.
        current = root
        for part in Path(resource).parts:
            if not current.is_dir() or part not in {p.name for p in current.iterdir()}:
                errors.append(f"{scene.name}: missing {resource}")
                break
            current = current / part
        else:
            if not candidate.is_file() or candidate.stat().st_size == 0:
                errors.append(f"{scene.name}: empty or invalid file {resource}")
            elif candidate.suffix.lower() in {".jpg", ".jpeg", ".png", ".webp"}:
                with candidate.open("rb") as stream:
                    header = stream.read(16)
                magic = {".jpg": b"\xff\xd8", ".jpeg": b"\xff\xd8", ".png": b"\x89PNG\r\n\x1a\n", ".webp": b"RIFF"}[candidate.suffix.lower()]
                if not header.startswith(magic) or (candidate.suffix.lower() == ".webp" and header[8:12] != b"WEBP"):
                    errors.append(f"{scene.name}: not a valid image header {resource}")
for error in errors:
    print(error, file=sys.stderr)
print(f"Checked {len(scenes)} rooms, {count} literal references, {len(errors)} errors")
sys.exit(bool(errors))
, content, re.MULTILINE))
    for resource in re.findall(r'"res://([^"]+)"', content):
        count += 1
        candidate = root / resource
        # Check exact case, including on Windows.
        current = root
        for part in Path(resource).parts:
            if not current.is_dir() or part not in {p.name for p in current.iterdir()}:
                errors.append(f"{scene.name}: missing {resource}")
                break
            current = current / part
        else:
            if not candidate.is_file() or candidate.stat().st_size == 0:
                errors.append(f"{scene.name}: empty or invalid file {resource}")
            elif candidate.suffix.lower() in {".jpg", ".jpeg", ".png", ".webp"}:
                with candidate.open("rb") as stream:
                    header = stream.read(16)
                magic = {".jpg": b"\xff\xd8", ".jpeg": b"\xff\xd8", ".png": b"\x89PNG\r\n\x1a\n", ".webp": b"RIFF"}[candidate.suffix.lower()]
                if not header.startswith(magic) or (candidate.suffix.lower() == ".webp" and header[8:12] != b"WEBP"):
                    errors.append(f"{scene.name}: not a valid image header {resource}")
for error in errors:
    print(error, file=sys.stderr)
print(f"Checked {len(scenes)} rooms, {count} literal references, {len(errors)} errors")
sys.exit(bool(errors))
