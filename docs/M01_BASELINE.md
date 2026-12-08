# M01 — Mobile baseline verification

Status: awaiting expanded CI and owner approval. Do not start M02 yet.

## Evidence checked 2026-12-08

- Current main: `767ca4b156b350425f55da7e245885f7493ecd90`. The current main itself has not received a fresh direct-branch run in this session.
- Prior PR #54 pre-migration head: `452f8787f155426af6cbcb638110ff6a2d29a880`, [successful run 47942805484](https://github.com/sinnes7kx/GhostGirl-Mobile/actions/runs/47942805484).
- Root-migration candidate head: `1df75471f48b88aacff5f7ab797eb2dc7a742b55`, [successful run 47948780458](https://github.com/sinnes7kx/GhostGirl-Mobile/actions/runs/47948780458), job 147081071214. The Actions checkout uses the PR merge ref, not a separately tested main head.
- Actual engine from job log: `4.5.1.stable.official.f62fdbde1`. Project declares 4.7; 4.7 compatibility has not been independently demonstrated.
- Resource checker: 14 rooms (12 campaign plus hub/daily), 209 literal references, 0 errors. Server unittest discovery: 4 tests passed.
- Clean import: succeeded; workflow rejects script/renderer errors.
- 27 headless suites succeeded, including all_rooms_smoke, actual puzzle solutions, Hall of Reflections lift/prism, feedback, hook/air/object controls, spell targeting, HUD transitions, records, secret rewards and main menu.
- Both graphical checks succeeded: atmosphere and lantern room render comparison. This is not a full visual review of the installed external painted asset packs, nor a phone playtest.

## Reproduction from the new root

```sh
python3 tests/check_resource_paths.py
python3 -m unittest discover -s server -p 'test_*.py'
godot --version
godot --headless --editor --path . --import --quit
godot --headless --path . --fixed-fps 60 res://tests/all_rooms_smoke.tscn
godot --headless --path . --fixed-fps 60 --script res://tests/seamstress_test.gd
```

Use isolated XDG_DATA_HOME and XDG_CONFIG_HOME on Linux as CI does. See .github/workflows/godot-validation.yml for all suites and the Xvfb commands.

## Coverage gap fixed in this update

The previous workflow did not invoke the existing standalone wardrobe regression `tests/seamstress_test.gd` (it is a SceneTree script, not a .tscn). Added a dedicated CI step with isolated test data, timeout, failure detection and the existing assertions for preview ownership, equipped-state restoration, wing mesh and motion, chain endpoints and bounded trails. No new gameplay features. Expanded workflow result is outstanding; do not describe the added test as passed until its run finishes.

## Remaining acceptance

Fresh merged-main baseline, actual Godot 4.7 test if available, strict installed raster pack tests, visual review of the wardrobe and props, and actual Android performance/control checks. No feature or milestone is marked owner-approved complete. Stay on M01 until the current scope is reviewed.
