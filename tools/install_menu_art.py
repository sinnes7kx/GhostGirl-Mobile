#!/usr/bin/env python3
"""Install the existing approved texture archive into this exact checkout."""
import argparse
import hashlib
from pathlib import Path, PurePosixPath
from zipfile import ZipFile

ROOT = Path(__file__).resolve().parents[1]
PACK = "GhostGirl_Living_Menu_Assets.zip"

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("archive", nargs="?", type=Path, default=ROOT / PACK)
    parser.add_argument("--check", action="store_true", help="verify installed files without writing")
    parser.add_argument("--replace", action="store_true", help="replace conflicting old texture versions")
    args = parser.parse_args()
    with ZipFile(args.archive) as z:
        if z.testzip() is not None:
            raise SystemExit("Corrupt archive")
        manifest = {}
        for line in z.read("MENU_ART_SHA256.txt").decode("utf-8").splitlines():
            if not line.strip():
                continue
            digest, name = line.split(maxsplit=1)
            manifest[name.strip().lstrip("*")] = digest.lower()
        textures = [name for name in z.namelist() if name.startswith("game/art/menu/") and name.endswith(".webp")]
        if len(textures) != 36 or len(set(textures)) != 36:
            raise SystemExit("Expected the complete 36-texture living menu pack")
        pending = []
        problems = []
        for name in textures:
            rel = PurePosixPath(name)
            if len(rel.parts) != 4 or ".." in rel.parts:
                raise SystemExit("Unexpected texture path: " + name)
            data = z.read(name)
            if hashlib.sha256(data).hexdigest() != manifest.get(name):
                raise SystemExit("Checksum mismatch: " + name)
            path = ROOT.joinpath(*rel.parts)
            if path.exists() and path.read_bytes() == data:
                continue
            if args.check or (path.exists() and not args.replace):
                problems.append(name)
            else:
                pending.append((path, data))
        if problems:
            raise SystemExit("Missing or different textures:\n" + "\n".join(problems) + "\nUse --replace only to restore the approved pack.")
        for path, data in pending:
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_bytes(data)
        print(f"Verified 36 original textures in {ROOT / 'game/art/menu'}; installed {len(pending)}.")
        print("Original audio is not copied by this installer.")

if __name__ == "__main__":
    main()
