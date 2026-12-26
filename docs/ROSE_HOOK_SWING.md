# Overhead Rose Hook swing

> The artwork described here was replaced by the layered 8×8 sheets in [CHARACTER_SHEETS.md](CHARACTER_SHEETS.md). Kept for the rules of play, which did not change.

The new `game/art/player/hd/hook_swing.png` is a transparent 2172 × 724 atlas. Right-facing frames 0–7 run across the top row; the bottom row mirrors each frame without reversing time. Cells are 271 × 362, with 2 pixels of outside padding on each horizontal edge. All poses share a hand anchor; the airborne feet are allowed to rise naturally instead of being forced onto a floor baseline.

The overhead pose is selected only when the hook really attaches to a ring. Speed along the pendulum tangent determines the flowing dress/hair phase; travel direction selects the direction row with a dead zone at the turn. Artwork leans toward the anchor around a torso pivot, and the separately drawn spectral chain starts at the actual grip after applying the sprite transform. The motion is presentation-only; the previous launch delay, rope physics, pulling, carrying and release boost remain unchanged. After release the previous action recovery runs, then normal locomotion resumes. Missing swing art falls back to the existing action pose.

Run after editor import:

```
godot --headless --path game -s res://tests/hook_swing_test.gd
godot --headless --path game res://tests/hook_player_test.tscn
godot --headless --path game -s res://tests/hook_action_test.gd
godot --headless --path game -s res://tests/animation_atlases_test.gd
```
