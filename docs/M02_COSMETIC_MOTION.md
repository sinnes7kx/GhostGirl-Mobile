# M02 — Living cosmetic motion regression

Review pending; no new gameplay content. Owner approved Godot 4.5.1; the project feature marker now declares 4.5. CI retains its existing 4.5.1 binary and checksum.

Base: af343da5e5a95733d5b88cbe270be51ef65d3d96 (merged Leaderboards correction PR #60). The owner archive plus final Leaderboards patch was reconstructed locally; the count and aggregate fingerprint of all 528 Git blob paths/SHAs matched the current main tree. The earlier M02 fixture was overlaid without changing production gameplay. Fresh import and graphical fixture executed using Godot 4.5.1 stable official f62fdbde1. All 59 assertions, including 20 screenshot writes, passed; 14 room scenes and 209 resource references checked with zero errors. No script or renderer error was observed.

The fixture covers both painted spell variants (launch, swept hit/miss, flight and impact expiry), near-expiry trail geometry, both painted wing styles and preview trails, two hook skins launching and latching on an actual ring, and isolated wardrobe ownership and preview restoration. The near-expiry case uses injected test state, not a reproduced production fault. The wardrobe fixture uses seeded test ownership, not actual earned rewards.

No artwork, reward odds, timing, physics, progression, existing UI or save schema changes. The workflow retains fixture captures and logs with existing render artifacts. CI on the review branch is required. Subjective frame-by-frame animation and phone testing remain separate gates; no device approval is claimed.

## Reproduce

From the repository root, import with Godot 4.5.1:
```sh
godot --version
godot --headless --editor --path . --import --quit
export XDG_DATA_HOME="$(mktemp -d)" XDG_CONFIG_HOME="$(mktemp -d)"
export GHOST_GIRL_CAPTURE_DIR="$(mktemp -d)"
LIBGL_ALWAYS_SOFTWARE=1 xvfb-run -a -s '-screen 0 1600x900x24' godot --path . --rendering-method gl_compatibility --audio-driver Dummy --fixed-fps 60 res://tests/cosmetic_motion_render_test.tscn
```

M03 remains gated on owner approval and review of the regression PR.
