"""Fail clean-checkout validation when required approved raster art is missing.

The 73-file digest is calculated from a canonical sorted JSON map of
repository-relative path -> SHA256. A deliberate replacement of approved art
must update the digest in the same reviewed commit. Never satisfy this test
using untracked, generated, external archive or vector substitutes.
"""
import argparse
import hashlib
import json
from pathlib import Path
import subprocess

ROOT = Path(__file__).resolve().parents[1]
APPROVED_DIGEST = "2b9840f96909b1ecdbbb9fa340c297a9fa407f668d491ca0d3b714c33cceee80"
REQUIRED = [
    "art/clockwork_nave/throwing_cog.png",
    "art/menu/alternate_backdrop.webp",
    "art/menu/dropdown_arrow.webp",
    "art/menu/exact_main.webp",
    "art/menu/exact_main_alternate.webp",
    "art/menu/exact_pause.webp",
    "art/menu/exact_records.webp",
    "art/menu/exact_settings.webp",
    "art/menu/exact_wardrobe.webp",
    "art/menu/exact_wardrobe_live.webp",
    "art/menu/main_backdrop.webp",
    "art/menu/menu_button.webp",
    "art/menu/menu_petal.webp",
    "art/menu/pause_backdrop.webp",
    "art/menu/pause_card.webp",
    "art/menu/pause_crest.webp",
    "art/menu/portrait_approved.webp",
    "art/menu/portrait_backdrop.webp",
    "art/menu/portrait_mist.webp",
    "art/menu/portrait_surround.webp",
    "art/menu/records_backdrop.webp",
    "art/menu/records_filter.webp",
    "art/menu/records_portrait.webp",
    "art/menu/records_row_selected.webp",
    "art/menu/records_tab_active.webp",
    "art/menu/records_tab_idle.webp",
    "art/menu/settings_card.webp",
    "art/menu/settings_frame.webp",
    "art/menu/slider_fill.webp",
    "art/menu/slider_rose.webp",
    "art/menu/slider_track.webp",
    "art/menu/toggle_off.webp",
    "art/menu/toggle_on.webp",
    "art/menu/wardrobe_carousel_0.webp",
    "art/menu/wardrobe_carousel_1.webp",
    "art/menu/wardrobe_carousel_2.webp",
    "art/menu/wardrobe_carousel_3.webp",
    "art/menu/wardrobe_carousel_4.webp",
    "art/menu/wardrobe_item_backing.webp",
    "art/parlour/icons/companion_pale_moth.png",
    "art/parlour/icons/companion_rose_wisp.png",
    "art/parlour/icons/dress_moonlace.png",
    "art/parlour/icons/glow_pale_wisp.png",
    "art/parlour/icons/glow_rose_spark.png",
    "art/parlour/icons/halo_moon.png",
    "art/parlour/icons/halo_thorn.png",
    "art/parlour/icons/hook_bleeding_heart.png",
    "art/parlour/icons/hook_default.png",
    "art/parlour/icons/hook_moonclasp.png",
    "art/parlour/icons/hook_silver_thorn.png",
    "art/parlour/icons/spell_default.png",
    "art/parlour/icons/trail_moon_dust.png",
    "art/parlour/icons/trail_rose_petals.png",
    "art/parlour/icons/veil_black_lace.png",
    "art/parlour/icons/wings_nocturne.png",
    "art/parlour/icons/wings_pale_moth.png",
    "art/parlour/world/companion_pale_moth.png",
    "art/parlour/world/companion_rose_wisp.png",
    "art/parlour/world/glow_pale_wisp.png",
    "art/parlour/world/glow_rose_spark.png",
    "art/parlour/world/halo_moon.png",
    "art/parlour/world/halo_thorn.png",
    "art/parlour/world/hook_moonclasp.png",
    "art/parlour/world/hook_silver_thorn.png",
    "art/parlour/world/trail_moon_dust.png",
    "art/parlour/world/trail_rose_petals.png",
    "art/parlour/world/veil_black_lace.png",
    "art/parlour/world/wings_nocturne.png",
    "art/parlour/world/wings_pale_moth.png",
    "audio/menu/menu_confirm.wav",
    "audio/menu/menu_option.wav",
    "audio/menu/menu_veil.wav",
    "audio/moonlit_menu.ogg"
]

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--print-manifest", action="store_true", help="print actual hashes for a deliberate art revision")
    args = parser.parse_args()
    tracked = set(subprocess.check_output(
        ["git", "-C", str(ROOT), "ls-files", "-z"]
    ).decode("utf-8").split("\0"))
    problems = []
    actual = {}
    for name in REQUIRED:
        path = ROOT / name
        if name not in tracked or not path.is_file():
            problems.append(f"Not tracked or missing: {name}")
            continue
        data = path.read_bytes()
        valid = (
            (name.endswith(".png") and data.startswith(b"\x89PNG\r\n\x1a\n"))
            or (name.endswith(".webp") and data[:4] == b"RIFF" and data[8:12] == b"WEBP")
            or (name.endswith(".wav") and data[:4] == b"RIFF" and data[8:12] == b"WAVE")
            or (name.endswith(".ogg") and data.startswith(b"OggS"))
        )
        if not valid:
            problems.append(f"Invalid asset format: {name}")
        actual[name] = hashlib.sha256(data).hexdigest()
    vectors = [p for p in tracked if p.startswith("art/parlour/") and p.lower().endswith(".svg")]
    if vectors:
        problems.extend("Legacy cosmetic SVG: " + p for p in sorted(vectors))
    if problems:
        print("\n".join(problems))
        print("Restore the approved binary artwork into the Git root and commit it. An external ZIP is not enough.")
        return 1
    manifest = json.dumps(actual, sort_keys=True, indent=2) + "\n"
    if args.print_manifest:
        print(manifest, end="")
    digest = hashlib.sha256(manifest.encode("utf-8")).hexdigest()
    if digest != APPROVED_DIGEST:
        print("Artwork differs from the recovered approved bytes:", digest)
        return 1
    print(f"PASS: {len(REQUIRED)} tracked approved raster/audio assets; no cosmetic SVG files.")
    return 0

if __name__ == "__main__":
    raise SystemExit(main())
