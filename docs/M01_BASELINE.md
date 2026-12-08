# M01 baseline — actual gameplay evidence

Status: in progress; no feature milestone advanced.

The root migration was merged into main at `76912def90ce6e7621b852181ad7d79fa0d3e664`. PR #54's root-migration head `1df75471f48b88aacff5f7ab797eb2dc7a742b55` passed [run 47948780458](https://github.com/sinnes7kx/GhostGirl-Mobile/actions/runs/47948780458). The current documentation PR #55 head `82caa13e4e922783ae1aa5b968face0815d1d417` passed [run 47950321510](https://github.com/sinnes7kx/GhostGirl-Mobile/actions/runs/47950321510). Those are PR merge-ref tests, not independent direct-main runs.

Verified prior log (job 147081071214): Godot 4.5.1 stable official f62fdbde1; 14 rooms, 209 resource references, zero resource errors; four server tests; clean import; 27 headless suites and two real graphical rendering tests. Project declares Godot 4.7; do not infer 4.7 compatibility.

Local Linux engine check: no Godot executable or Linux engine ZIP found in the accessible attachments/library. The previously supplied download URL could not be resolved by the local runtime (curl error 6). No local game execution or manual visual playtest occurred. GitHub CI remains the executable engine path.

## Expanded validation in this revision

- Restore the dedicated wardrobe regression which was committed after PR #54's merge head. Wrap the standalone test in a normal scene so autoloads and teardown use the same test infrastructure.
- Graphical first-room playtest loads the actual Weighed Door scene, starts at its authored spawn, walks, hooks the crate, throws it to the plate, swings and exits using input actions. No teleport, forced pickup, or direct puzzle completion. Prints first movement, walk-pose and hook-state response in simulated 60 Hz ticks; these are not physical device latency measurements.
- Saves stage screenshots and the playthrough log in the existing workflow artifact. No external painted art packs are in the clean CI checkout.
- These tests passed in run 47951446225. They are repeatable engine-driven input tests, not a substitute for hands-on visual inspection or subjective animation comparison.

Reproduce from repository root with Godot installed:
```sh
godot --version
godot --headless --editor --path . --import --quit
godot --headless --path . --fixed-fps 60 res://tests/seamstress_test.tscn
GHOST_GIRL_CAPTURE_DIR=/tmp/ghostgirl-captures godot --path . --rendering-method gl_compatibility --audio-driver Dummy --fixed-fps 60 res://tests/mission_playtest.tscn
```
Create the capture directory before running. Use a disposable test profile. The CI runner uses isolated data/config directories.

No new gameplay features, art or mechanics. Actual engine 4.7, installed raster assets, continuous motion review, human control feel and Android verification remain outstanding. M01 requires owner acceptance before M02.

## Verified graphical mission result — 2026-12-08

[Run 47951446225](https://github.com/sinnes7kx/GhostGirl-Mobile/actions/runs/47951446225), head `ab7c55506bae987e45b1e4a063b0c3a570231c74`, job 147090289867, succeeded. All 28 headless suites and three graphical checks passed, including wardrobe ownership/try-on, wing spring, chain endpoints and bounded trails. Log records movement_ticks=2, walk_pose_ticks=2, hook_state_ticks=2 at 60 Hz simulation. The real first mission was solved using input actions from the authored spawn. No engine script or renderer errors in the retrieved log. Artifact [16118801907](https://github.com/sinnes7kx/GhostGirl-Mobile/actions/runs/47951446225/artifacts/16118801907) contains the eight actual 1280×720 mission screenshots, two lantern render comparisons and playtest log. Retrieved and inspected all eight mission captures: gothic room art, grounded idle/walk poses, held and thrown crate, open gate, stretched chain and exit are visible in their appropriate states. Character occupies a relatively small portion of the screen at this camera scale; touch controls can overlap foreground objects at the right edge, particularly the plate. Still images do not verify foot motion, pose continuity or real input latency. Clean-checkout art only; external PNG packs and device not tested.

This revision adds the existing directional animation atlas checks to CI, with corrected orb expiry timing (the projectile has both flight and impact phases). The graphical mission recorder now retains a bounded sequence of 320×240 player-centered rendered crops every three physics ticks, with matching position, velocity, animation ID, frame, progress and hook-state CSV. This is diagnostic footage sampled at 20 Hz simulation, not real-time video or proof of manual control. It does not modify the scene, camera, inputs, movement or timings. The new capture and atlas checks passed in run 47952168625. No new feature scope. M01 still requires owner approval and documented outstanding engine/device and animation-quality gates.

## Chronological motion review — 2026-12-08

[Run 47952168625](https://github.com/sinnes7kx/GhostGirl-Mobile/actions/runs/47952168625), head `ddd5d24bb545ede64935903ac3695dc962fc8bbf`, actual checked-out PR merge commit `f55119908cc7813fcf757c8abc9043200d83f415`, job 147092782212, succeeded under Godot 4.5.1. All 29 headless suites and three graphical checks passed, including the newly enabled atlas test. The first mission again completed by input actions, and movement, walk and hook response remained two 60-Hz ticks. [Artifact 16117824143](https://github.com/sinnes7kx/GhostGirl-Mobile/actions/runs/47952168625/artifacts/16117824143) contains 187 sequential 320×240 player-centered frames, trace.csv, eight wide mission captures and logs. ZIP integrity verified locally. CSV inspection found 186 successive three-tick intervals (9.3 s elapsed between first and last samples), eight actual rightward action states and 19 airborne samples. All eight walk frames occur. Walk phase advances by 20 world units per animation frame (160 per cycle); 35 consecutive walking sample intervals showed the distance coupling, not proof of actual planted-foot accuracy. Eighteen stationary carrying samples stayed on frame zero. Visual contact-sheet review of representative frames confirms readable walk, hook reach, cargo carry/throw, swing and release silhouettes. The held crate partially obscures the face from the side; record as a visual-review candidate, not an accepted defect or changed feature. No spell cast or leftward input in this particular mission, no installed external PNGs, no subjective comparison or actual device latency. A 20 fps review video was assembled from the real rendered captures without interpolating frames.

Added a standard-library trace checker to future graphical CI runs, checking capture ordering, image headers and size, phase/travel coupling, grounded walk, stationary carrying and expected states. It is intentionally specific to this mission and its existing 160-unit gait cycle, not an animation-quality score. New CI result pending. No gameplay changes. The repeatable baseline is available for user review; merge/main baseline, external raster verification, Godot 4.7 and hands-on/device validation still outstanding. Do not start M02 without owner acceptance.
