# Wandering Anchor — Rose Clocktower

The owner's supplied rose crescent pendulum replaces the decorative weight in **this room only**. The original source WebP is preserved byte-for-byte, with its transparency and aspect ratio. A larger bob is hung from the original pivot by the existing painted chain, behind the collision-aligned platforms. The original 1020-unit suspension, 13-degree swing, four-second period and non-interactive behavior remain. The actual hook ring, lifts, seals, gates, platforms, secret watch and campaign progression are unchanged. Other pendulums retain their original Gothic weight.

An original generated gothic clocktower painting with moonlit windows, rose ornament, carved stone, and recessed clockwork is fitted to the exact 1600×1450 world rectangle at (0,-150), without painting walkable platforms into it. The shared gallery renderer has an opt-in continuous stone coping style for this room, replacing its checkerboard material without changing geometry. The background is on its own negative-z layer, with the pendulum between it and the gallery art. This prevents the room's root backdrop from covering the playable ledges. Existing atmosphere effects remain.

## Required artwork

Both WebPs are now present on main and this PR branch, verified byte-for-byte against the delivered ZIP. No further artwork upload is required.

- art/wandering_anchor/clocktower.webp — 1600×1450, SHA-256 9c582b3b3df9b70b295a8709037cadc7e842f8fd6541dfe25cd06b5d67ffcc33
- art/wandering_anchor/rose_pendulum.webp — 1024×1536, SHA-256 84796927a267cc7f45a33e8e16a5afde85e964ef2efda415d32243da201bea3b

If the files are absent in a local copy, the room remains playable using existing painted masonry and the original weight. The scene uses both installed assets after Godot imports them. A selective export must include the new art paths. No existing binary assets are replaced globally.

## Verification

Reviewed main 754d7375894976398ac04af4fd80191d0315a89c. Actual Godot 4.5.1 local run: import clean; wing_two_test 28/28 gameplay assertions; wandering_anchor_art_test 11/11 installed-art headless, 14/14 graphical (three screenshots), and 9/9 absent-art fallback. The full Wing II fixture uses actual movement/spell/hook input, solves both rooms, collects watches and tests recovery. The art test verifies motion, relative layers, original geometry, aspect ratio, and the unchanged functional anchor. All six modified/new script and test blobs (excluding the room scene) match locally tested files. The engine used the earlier uploaded project archive with the M03 artwork and equivalent scene changes, rather than a full latest-main checkout. That archive lacks the latest swinging lantern and timed HUD title implementation. Fresh branch CI and visual/device review remain required. Captures used an actual game render and an additional developer camera; not performance benchmarks.

CI follow-up: the original missing-file failure is resolved by merging current main (4455eac7c00dd5f12c27e6699d81a4b9a6c115bd) into this branch. The sole overlapping file was props/pendulum.gd; the owner's silver color property and values are retained with the custom bob and chain implementation. Both uploaded asset Git blob IDs match the supplied ZIP. Fresh CI is required to verify the merged branch.
