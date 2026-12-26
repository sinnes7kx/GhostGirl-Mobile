# Object interaction animations

> The artwork described here was replaced by the layered 8×8 sheets in [CHARACTER_SHEETS.md](CHARACTER_SHEETS.md). Kept for the rules of play, which did not change.

Three new original transparent 2172 × 724 PNG atlases: `object_pickup`, `object_carry`, and `object_throw`. Each has eight chronological 271 × 362 cells per direction, starting at x=2; right is the upper row and left is the exact per-cell mirror below. The common foot baseline is 335 and the original HD display scale is 0.30. The artwork contains no crate or other object.

- Tap Hand (K/F) near a light crate: reach down, grasp and lift in 0.5 seconds; the actual rigid body is reserved and carried separately. Hook-pulled crates go directly into the carry stance.
- Carry idle holds frame zero; walking uses all eight frames at movement-scaled speed. The real object follows authored hand anchors. The body remains frozen with collision disabled while held, as before.
- Tap Hand while carrying: windup and release on frame five (0.25 seconds), followed by recovery. The throw trajectory uses the same authored release origin as the physics body. Existing launch velocity is unchanged; origin is now at the hand rather than overhead. Throw and drop explicitly synchronize the physics-server body transform and velocity, fixing a reproducible stale-body-state release failure.
- Hold Hand for 0.35 seconds: play pickup in reverse and set down the real object, without launch velocity. The authored direction stays fixed for each one-shot action. Falling resets animation/held state. Spell/hook input cannot initiate conflicting actions during the short one-shot sequence.
- These are visual interaction changes, not new object types. Older fallback artwork and immediate direct interaction methods remain available when the HD atlas set is missing.

The repository's main tree was missing the previously merged overhead swing files; this PR restores those exact earlier assets/helpers/tests and retains the corresponding player integration.

After importing the project, run:

```sh
godot --headless --path game res://tests/object_player_test.tscn
godot --headless --path game res://tests/weighed_throw_fixture.tscn
godot --headless --path game res://tests/hook_player_test.tscn
godot --headless --path game -s res://tests/hook_swing_test.gd
godot --headless --path game -s res://tests/hook_action_test.gd
godot --headless --path game -s res://tests/animation_atlases_test.gd
```

Godot 4.5.1 fixture: 25 new interaction checks, 65 existing animation/hook checks and a Level 1 gap/pressure-plate/gate check passed (91 distinct checks). The gap check passed three consecutive runs after the physics-server synchronization fix. Actual Player, Crate, HookRing, PressurePlate and Gate scripts ran with real physics; unrelated autoloads were stubbed. The gap fixture uses the authored Level 1 coordinates but is not a full scene playthrough. Full authored-room and physical phone testing remains outstanding.
