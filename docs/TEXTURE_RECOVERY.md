# Texture regression investigation — 2026-12-10

Owner reported disappearing textures after the latest updates. Reviewed main 754d7375894976398ac04af4fd80191d0315a89c (merge #81) and its first parent 37fb613567613c60939b8ac45371f7bb5bf766ed. Both complete recursive Git trees were inspected. All 202 tracked PNG/JPG/WebP/WAV/OGG blobs are still present with identical Git object IDs across that merge, including the Sunken Ziggurat sanctuary painting. No orphaned .import source paths by filename. The previous PR #81 clean-checkout workflow run 48572384650 succeeded; its actual rendered screenshots of the first two levels, menus, wardrobe and both wing previews were inspected. Those views still contain artwork, but that run does not cover every room visually. This is not a diagnosis of the specific missing texture on the owner's machine.

## New checks and local repair

Run from the root with Python 3:

    python tools/audit_textures.py

It lists the exact missing or changed source files, checks source paths in .import metadata and uses the reviewed full Git blob inventory. It is read-only by default. Deliberate approved asset edits require updating the manifest in the same reviewed PR. No image replacements are invented.

If the source audit passes but Godot still shows missing textures, close the editor and try:

    python tools/audit_textures.py --godot "C:/path/to/Godot_v4.5.1-stable_win64.exe" --rebuild-cache

The optional repair backs up only generated .godot data into a sibling directory and performs a clean Godot import. The actual executable location must be supplied. Source assets and user:// saves are not deleted. If source files differ, the tool stops without moving the cache. Use the resulting log to identify unresolved imports. No guarantee that reimport fixes a rendering-layer bug.

CI now validates all 202 source blobs and loads 155 runtime raster textures through Godot after import (22 concept/documentation images under tracked .gdignore markers remain covered by the source audit). A new graphical survey captures spawn and overview frames for each of the twelve campaign rooms into the existing workflow artifact. The blank-frame smoke check is not a substitute for inspecting artwork and alignment. The survey is intended to identify room-specific visual regressions without altering gameplay.

## Remaining work

Fresh CI must run these new checks. Direct latest-main checkout is unavailable in the local container (GitHub DNS access blocked); the earlier local archive does not contain all merged polish changes. No exact missing texture has been reproduced yet. The user can provide an affected room name or screenshot, or the audit/reimport log, to isolate the specific issue. Preserve the approved artwork and avoid speculative substitutions or rolling back gameplay polish. No server work.

CI follow-up: run 48650624996 failed solely at the new runtime asset audit: 22 intentionally ignored concept/documentation images have no Godot loader. Both .gdignore files are tracked. The runtime audit now excludes only those two explicitly ignored reference directories when their markers exist. All 202 original source hashes remain enforced; no game texture is exempted. Fresh CI is required to verify subsequent stages.
