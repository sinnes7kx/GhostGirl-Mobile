# HD character animations

> The artwork described here was replaced by the layered 8×8 sheets in [CHARACTER_SHEETS.md](CHARACTER_SHEETS.md). Kept for the rules of play, which did not change.

All three transparent PNG atlases are exactly **2172 × 724 pixels**. Rows are right then left; each row is chronological frames 0–7. The usable cells are 271 × 362, starting at x=2, with two outer padding pixels per side. Frame origin is the foot baseline at y=335 within each row. The left row is mirrored per frame, never reversed in time. Hook idle runs at 8 FPS; walk and one-shot spell casting run at 12 FPS. Original legacy textures remain for actions without dedicated new art.

The prototype enables spell casting with L/Q or the crescent touch button while standing still, grounded, hands free and not using the hook. Individual rooms may disable the exported player spell_enabled setting. Movement or another action interrupts the cast. Frame 4 (the fifth pose) triggers a separate, temporary visual moon orb and emits moon_spell_cast(origin, direction). The orb is not part of the sprites and does not change puzzle physics or deal damage. Spell puzzle effects are future work.

After importing the project, run:

```sh
godot --headless --path game -s res://tests/animation_atlases_test.gd
```

The atlas/effect test passed in an isolated Godot 4.5.1 project with the exact PNGs and scripts. All 24 mirrored frame pairs were compared pixel by pixel. Full player-controller and physical phone testing are still required.
