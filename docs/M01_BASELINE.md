# M01 baseline — actual gameplay evidence

Status: in progress; no feature milestone advanced.

The root migration was merged into main at `76912def90ce6e7621b852181ad7d79fa0d3e664`. PR #54's root-migration head `1df75471f48b88aacff5f7ab797eb2dc7a742b55` passed [run 47948780458](https://github.com/sinnes7kx/GhostGirl-Mobile/actions/runs/47948780458). The current documentation PR #55 head `82caa13e4e922783ae1aa5b968face0815d1d417` passed [run 47950321510](https://github.com/sinnes7kx/GhostGirl-Mobile/actions/runs/47950321510). Those are PR merge-ref tests, not independent direct-main runs.

Verified prior log (job 147081071214): Godot 4.5.1 stable official f62fdbde1; 14 rooms, 209 resource references, zero resource errors; four server tests; clean import; 27 headless suites and two real graphical rendering tests. Project declares Godot 4.7; do not infer 4.7 compatibility.

Local Linux engine check: no Godot executable or Linux engine ZIP found in the accessible attachments/library. The previously supplied download URL could not be resolved by the local runtime (curl error 6). No local game execution or manual visual playtest occurred. GitHub CI remains the executable engine path.

## Expanded validation in this revision

- Restore the dedicated wardrobe regression which was committed after PR #54's merge head. Wrap the standalone test in a normal scene so autoloads and teardown use the same test infrastructure.
- Graphical first-room playtest loads the actual Weighed Door scene, starts at its authored spawn, walks, hooks the crate, throws it to the plate, swings and exits using input actions. No teleport, forced pickup, or direct puzzle completion. Prints first movement, walk-pose and hook-state response in simulated 60 Hz ticks; these are not physical device latency measurements.
- Saves stage screenshots and the playthrough log in the existing workflow artifact. No external painted art packs are in the clean CI checkout.
- These new tests are pending a fresh CI run. They are repeatable engine-driven input tests, not a substitute for hands-on visual inspection or subjective animation comparison.

Reproduce from repository root with Godot installed:
```sh
godot --version
godot --headless --editor --path . --import --quit
godot --headless --path . --fixed-fps 60 res://tests/seamstress_test.tscn
GHOST_GIRL_CAPTURE_DIR=/tmp/ghostgirl-captures godot --path . --rendering-method gl_compatibility --audio-driver Dummy --fixed-fps 60 res://tests/mission_playtest.tscn
```
Create the capture directory before running. Use a disposable test profile. The CI runner uses isolated data/config directories.

No new gameplay features, art or mechanics. Actual engine 4.7, installed raster assets, screenshot review, human control feel and Android verification remain outstanding. M01 requires owner acceptance before M02.
