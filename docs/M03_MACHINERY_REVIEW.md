# M03 — Cog contact feedback and painted machinery audit

First scoped change only; M03 remains open. Base: 8d969aaf3c9c2810f19bfc2a08372c98c6600192 (merged PR #61). Godot 4.5.1 stable official f62fdbde1.

The current tree includes the original painted throwing cog and clock deck, but no elevator_deck_gothic.png, elevator_deck_aztec.png or six biome_props PNGs referenced by the optional art loaders. Do not claim those textures are installed or replace accepted art with placeholders. The graphical lift capture shows the current fallback deck. Recovery or authoring of these missing assets is separate work.

The original Second Hand art controller interpreted falling below its speed threshold as landing; a controlled vertical launch with the previously-thrown flag set reproduced an airborne cue, followed by another on contact (3 regression assertions failed). This fixture is not a claim that the normal scripted throw has that trajectory. The revised controller uses actual body-entered contacts, queues audio and visual feedback outside the physics callback, and bounds repeat effects with a 0.18 s cooldown. No changes to the collider, mass, locked body rotation, throw impulse, receiver latch logic, lift physics, progression or artwork.

Local test base was reconstructed from the user archive and reviewed overlays. The M02 evidence Markdown differed from the committed documentation; no runtime difference was identified. The reconstructed source path/blob fingerprint matched the 532-file Git tree after accounting for the changed test files and that documentation. Seven targeted headless suites completed with zero failures: second_hand_test, hall_of_reflections_test, wing_two_test, daily_moon_test, ancient_reliquary_test, feedback_test, object_player_test. The unchanged-code repro failed before the fix. Resource path checks passed. Xvfb graphical runs captured the airborne cog, real contact, real latch and player at the lift's top dock, but the complete graphical playthroughs exceeded the software-rendering time limit. Do not count them as full graphical suite passes. Headless complete solutions passed. No device testing or new art acceptance.

Use the existing test scenes with isolated user data:
```sh
godot --version
godot --headless --editor --path . --import --quit
export XDG_DATA_HOME="$(mktemp -d)" XDG_CONFIG_HOME="$(mktemp -d)"
godot --headless --path . --fixed-fps 60 res://tests/second_hand_test.tscn
```
For graphical captures, set GHOST_GIRL_M03_CAPTURE_DIR to an absolute writable directory and run the second_hand_test and hall_of_reflections_test scenes in a graphical Godot session with --fixed-fps 60. The capture option is intentionally not set in the ordinary headless CI.

M03 remains in progress: missing painted biome assets, complete visual review and physical device checks are outstanding. No new milestone is approved.
