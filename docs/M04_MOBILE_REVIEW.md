# M04 mobile input and performance review

Base: main `4c4cf2483a798cdec44ba4c839f8024b61c9a6f9` (PR #65 merged). Engine: Godot 4.5.1.stable.official.f62fdbde1. Tests used the earlier uploaded project archive plus the merged PR #65 touch files; modified production/test blobs were checked against GitHub, but this was not a fresh checkout of all main assets. No changes to campaign IDs, art, saves, throw timing or normal gameplay physics.

## Observations and fixes

- Canceling a held hand touch triggered the normal release-to-throw path after resuming. Original focused fixture failed five cases (cancel, pause/resume, focus loss, layout reconfigure, last of duplicate canceled fingers). Touch cancellation now clears only the pending hand gesture, not a carried object or an already committed action.
- Owned touch release/drag is consumed; new touches cannot activate actions while the transition veil is active. Held controls clear during a real restart; a new press works after restart.
- Idle controls no longer reassign all texture properties each frame after the fade settles. Context, spell availability, safe-area changes and active gestures still refresh visuals. Empty clipped safe-area rectangles fall back to the viewport.
- Layout test covers 20 synthetic safe-rectangle/handedness/scale combinations. This checks touch geometry, not Android OS safe-area mapping or real HUD readability.

## Local validation

Run with a disposable XDG data/config directory and `godot --headless --path . --fixed-fps 60 res://tests/<name>.tscn`.
- m04_touch_lifecycle_test: 18/18, including intentional tap throw, hold drop, two-finger pause and restart.
- m04_touch_layout_test: 23/23, including idle refresh behavior.
- m04_touch_edge_test: 18/18.
- hook_aim_test: 17/17; hud_flow_test: 26/26; object_player_test: 31/31; all_rooms_smoke: 92/92; weighed_throw_fixture: successful physical throw and plate activation.
- No script errors in the recorded runs. Fresh CI is required.

## Opt-in profiler

Use the editor to open `tests/m04_mobile_profile.tscn`, change room and sample length in the Inspector, and run the current scene. Desktop CLI example (no fixed FPS and no headless renderer):

```sh
godot --path . --rendering-method gl_compatibility res://tests/m04_mobile_profile.tscn -- --profile-seconds=20 --profile-room=res://rooms/second_hand.tscn
```

The developer scene loads a room, waits for warmup, measures wall-clock frame intervals and Godot monitors, prints JSON and saves `user://m04_mobile_profile.json`. It exits at the end. Use a disposable user-data profile and avoid finishing the room during profiling. It is not part of the production scene tree. Do not compare fixed-FPS or headless results to device results.

Smoke run: 1280x720, Linux/X11 Mesa llvmpipe CPU renderer, The Weighed Door, 2 seconds after warmup, 33 frames, 16.02 average FPS, p50 63.307 ms, p95 71.667 ms, p99 76.245 ms, load/ready 2076.306 ms, peak Godot static memory 45,261,201 bytes. VSync control unavailable. These are harness validation numbers, not mobile performance or an optimization benchmark.

## Physical Android gate (not yet run)

Use a separate debug export of the project with the profiler scene as temporary main scene; do not commit that main-scene change. Use a normal debug build for the interaction checks. Record device/model, OS, display resolution/refresh, build/commit, thermal conditions, idle and active 20-second samples in Weighed Door, Second Hand, Hall of Reflections and a cosmetic-heavy room. Repeat each sample and copy the JSON or log before the next run. Static memory is a Godot monitor, not total process RSS; obtain process memory separately from Android tooling if available. Compare p95 and sustained frame times to 16.67 ms (60 FPS) or an approved low-end 33.33 ms (30 FPS) target. Do not use the development profiler scene for restart acceptance.

Manually verify normal and mirrored controls, minimum/maximum button size, simultaneous movement/hook/jump, canceled hand, app background/resume, safe areas/notches, pause/restart, HUD text, audio and save/reload on the chosen phone. Record observed defects rather than assuming success. M04 remains in progress until physical device review and user approval.
