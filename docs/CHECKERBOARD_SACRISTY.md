# Wing I — Checkerboard Sacristy (Room 3)

Continue from Lantern Bride. Push the carved stone onto the brass receiver until it latches. The gate opens and six independent tiles drop into the chasm, one after another. Jump over the latched stone, hook the overhead ring, and release at the far bank. A pocket watch reveals itself near the far landing after activation. It uses the same watch save as Lantern Bride, with its own ID. Replay restores the stone, gate and tiles but retains the collectible. Completion does not grant a chest roll; the next room is not implemented yet.

## Art and scene construction

The original Sacristy painting from the local Clockwork Nave art pass is reused (not the same painting as either previous room). The bridge's full painted surface is split into six independent tiles; the background under them is filled with matching chasm fog. The stone uses a desaturated, darkened version of the carved crate texture. The gate, ring, chain, plate and spikes reuse the shared Level 1 assets. Player atlases and movement code are unchanged. Room coordinates and collision remain editable in Godot.

## Validation

Godot 4.5.1: 18 Sacristy checks, 18 Level 1/2 regression checks, 6 reusable-prop checks passed in a local fixture. The 18 Sacristy checks also pass with the newer airborne player scripts and atlases layered in. The puzzle uses actual movement input, jumping, hooking and exit detection; the optional watch check positions the player for collection. The fixture uses actual player, crate, ring, plate, gate, HUD, and touch scripts, simplified Room/Block/Zone scripts and stub cosmetics/reward services. OpenGL previews captured before and after the collapse. Full unmodified checkout and phone testing remain outstanding.

After importing the project, run:

```sh
godot --headless --path game --fixed-fps 60 res://tests/sacristy_test.tscn
godot --headless --path game --fixed-fps 60 res://tests/lantern_bride_test.tscn
godot --headless --path game --fixed-fps 60 -s res://tests/clockwork_props.gd
```
