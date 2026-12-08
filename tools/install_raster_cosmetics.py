#!/usr/bin/env python3
"""Verify and install the approved raster-only cosmetic pack into Git root."""
import argparse
import hashlib
import json
from pathlib import Path, PurePosixPath
from zipfile import ZipFile

ROOT = Path(__file__).resolve().parents[1]
PACK_SHA = "6c5062280a645df19663aa58c46face012e3e0c01ed5d966f8095f756525508f"
REQUIRED = ["hook_silver_thorn","hook_moonclasp","wings_pale_moth","wings_nocturne","trail_rose_petals","trail_moon_dust","glow_rose_spark","glow_pale_wisp","halo_thorn","halo_moon","companion_pale_moth","companion_rose_wisp","veil_black_lace"]
PNG = b"\x89PNG\r\n\x1a\n"

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("archive", type=Path)
    parser.add_argument("--check", action="store_true")
    parser.add_argument("--replace", action="store_true", help="explicitly replace a conflicting PNG")
    args = parser.parse_args()
    if not (ROOT / "project.godot").is_file():
        raise SystemExit("Root project.godot not found")
    if hashlib.sha256(args.archive.read_bytes()).hexdigest() != PACK_SHA:
        raise SystemExit("Unexpected archive checksum; use the approved v2 pack")
    with ZipFile(args.archive) as z:
        if z.testzip() is not None:
            raise SystemExit("Corrupt archive")
        manifest = json.loads(z.read("RASTER_COSMETICS_SHA256.json"))
        expected = {f"art/parlour/{kind}/{item}.png" for item in REQUIRED for kind in ("world", "icons")}
        if len(manifest) != 31 or not expected <= manifest.keys():
            raise SystemExit("Incomplete PNG set")
        pending, conflicts = [], []
        for name, digest in manifest.items():
            rel = PurePosixPath(name)
            if rel.is_absolute() or ".." in rel.parts or not name.endswith(".png") or not (name.startswith("art/parlour/world/") or name.startswith("art/parlour/icons/") or name == "art/clockwork_nave/throwing_cog.png"):
                raise SystemExit("Unexpected path: " + name)
            data = z.read(name)
            if not data.startswith(PNG) or hashlib.sha256(data).hexdigest() != digest:
                raise SystemExit("PNG validation failed: " + name)
            dest = ROOT.joinpath(*rel.parts)
            if not dest.resolve().is_relative_to(ROOT.resolve()):
                raise SystemExit("Unsafe destination: " + name)
            if dest.is_file() and dest.read_bytes() == data:
                continue
            if args.check or (dest.exists() and not args.replace):
                conflicts.append(name)
            else:
                pending.append((dest, data))
        if conflicts:
            raise SystemExit("Missing or different files:\n" + "\n".join(conflicts) + "\nUse --replace only to install approved artwork over a differing local version.")
        for path, data in pending:
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_bytes(data)
        print(f"Verified 31 PNG files, installed {len(pending)}. All thirteen world/card pairs accounted for.")

if __name__ == "__main__":
    main()
