# Clean-checkout validation

PR #17 consolidates the room changes onto main while retaining the airborne animation update. The original Level 1 JPEG was verified byte-for-byte against the repository blob and imported successfully using Godot 4.5.1. In a separate local OpenGL fixture containing that JPEG and the three exact committed atmosphere source files, all nine checks passed: texture size, generated noise, two overlays, viewport coverage and input transparency, rendered pixel difference (6,131 sampled pixels changed), HUD isolation, camera-relative rays and world-space fog. This is not a full-room playthrough.

The new workflow checks actual repository files in a fresh checkout, imports all resources, instantiates every puzzle room and the Parlour, validates the HD atlas dimensions and progression links, runs the existing input-driven puzzle and character tests, then executes the graphical atmosphere test. It uses isolated test save directories and timeouts. Its outcome is not claimed until Actions reports a completed run.

Local reproduction after importing:
- godot --headless --path game --fixed-fps 60 res://tests/all_rooms_smoke.tscn
- godot --path game --rendering-method gl_compatibility --fixed-fps 60 res://tests/atmosphere_test.tscn

The second command needs a graphical display. A physical phone test and full final art review remain separate requirements. No level geometry, player sprites, physics, or existing save paths have been modified in this validation commit.
