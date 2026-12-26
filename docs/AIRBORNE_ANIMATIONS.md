# Airborne character animations

> The artwork described here was replaced by the layered 8×8 sheets in [CHARACTER_SHEETS.md](CHARACTER_SHEETS.md). Kept for the rules of play, which did not change.

Two transparent 2172 × 724 PNG atlases add 32 directional cells: `hook_jump` and `hook_release`. Each has eight right-facing chronological cells on top and individual mirrored left-facing cells below. The 271 × 362 regions start at x=2; the existing 0.30 scale and y=335 ground baseline are retained. The art is separate from the physics body.

Jump frame 0 is an immediate takeoff pose (no input delay), frames 1–2 are ascent, 3 is the apex, 4 is descent, and 5–7 are contact-driven landing/recovery. The airborne poses are selected by vertical velocity and elapsed air time, not a pre-scripted trajectory. A boosted swing release selects its own eight-frame sequence for 340 ms, returning to normal airborne poses or landing as appropriate. Landing recovery takes 210 ms and is interruptible by a new jump, hook, spell or object action. Carrying still takes precedence, using the existing carry poses; dedicated airborne carrying is not part of this change.

Existing movement, jump and rope physics constants, collision shape and throw parameters are unchanged. Existing artwork is untouched. Respawn cancels transient air presentation; the chain disappears at the actual hook release as before.

Validation (Godot 4.5.1, isolated project using actual player, crate and ring scripts and stub cosmetics autoload):

```
godot --headless --path game --editor --import --quit
godot --headless --path game res://tests/air_player_test.tscn
godot --headless --path game res://tests/hook_player_test.tscn
godot --headless --path game -s res://tests/animation_atlases_test.gd
godot --headless --path game -s res://tests/hook_action_test.gd
godot --headless --path game -s res://tests/hook_swing_test.gd
godot --headless --path game res://tests/object_player_test.tscn
godot --headless --path game res://tests/weighed_throw_fixture.tscn
```

Full authored room playthrough and physical mobile testing are still outstanding.
