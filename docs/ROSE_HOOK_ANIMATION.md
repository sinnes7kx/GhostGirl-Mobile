# Rose Hook action animation

> The artwork described here was replaced by the layered 8×8 sheets in [CHARACTER_SHEETS.md](CHARACTER_SHEETS.md). Kept for the rules of play, which did not change.

The new original `game/art/player/hd/hook_use.png` is a transparent 2172 × 724 PNG matching the existing HD atlases: right-facing frames 0–7 in the upper row, per-frame mirrored left-facing frames 0–7 in the lower row. Each cell is 271 × 362, with two outer padding pixels per side. Foot baseline y=335, same art scale 0.30 as the hook idle/walk and spell atlases. The rose head was removed from the extended poses to avoid a second baked-in hook during tethered gameplay.

- Frames 0–2: 150 ms anticipation. The target is retained and validated again at launch. This deliberately adds a short windup to the formerly instantaneous hook; range, flight speed, pull speed and pendulum physics are unchanged.
- Frames 3–5: extension, flight, sustained tether. The final pose is held rather than looping while pulling or swinging. The drawn chain starts at a frame-dependent visual hand anchor; physics uses the existing hand origin.
- Frames 6–7: 140 ms recovery; pickup, respawn or a new spell clear the action. Direction rows retain the same chronological order.

The existing spell, carry and locomotion mechanics remain; carrying still uses its older artwork. The grounded extension is also the temporary swing pose (a dedicated overhead swing animation is a future art pass). If the new PNG is absent, the loader composes a fallback from the existing HD idle and spell poses.

## Tests

Import with Godot and run:

```sh
godot --headless --path game -s res://tests/hook_action_test.gd
godot --headless --path game res://tests/hook_player_test.tscn
godot --headless --path game -s res://tests/animation_atlases_test.gd
```

Godot 4.5.1: 28 action state checks, 13 real Player/Crate/HookRing fixture checks, 11 earlier animation checks. All passed with the new texture. Eight mirrored pairs verified pixel-for-pixel. Full authored room playthrough and physical smartphone testing are not yet verified.
