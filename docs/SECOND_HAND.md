# Wing I / Room 4 — Second Hand

The clocktower is a distinct painted environment. The painting contains the stationary clock face, while the gear, socket, movable brass hand, horizontal footplate, portcullis and doorway opening are separate assets. Ghost Girl's existing atlases and player controller are not changed.

## Puzzle

1. Pick up the missing gear (or retrieve it using the Rose Hook).
2. Use the existing throw preview to throw the gear into the brass socket on the near bank. A settled gear must have been thrown; placing it by hand does not activate the mechanism. A missed throw can be recovered, and a gear that falls into the pit respawns.
3. The mechanism latches the gear in place, opens the gate, and powers the minute hand. The hand travels along its upper arc with a five-second dwell at each dock. Jump onto the horizontal footplate and let the moving physics body carry you across.
4. Collect the optional hidden watch on the far bank and reach the doorway. Completion requires a confirmed mid-arc ride as well as a powered clock.

The gear is deliberately latched for this first version; extracting it to stop the clock is not implemented. Replaying restores the puzzle state, but retains the watch. Level 3 now leads here; Level 4 currently ends at the existing preview completion menu, pending the next room. No paid purchases or chest rolls are introduced.

## Validation

Godot 4.5.1, after import:

```
godot --headless --path game --fixed-fps 60 res://tests/second_hand_test.tscn
godot --headless --path game --fixed-fps 60 res://tests/lantern_bride_test.tscn
godot --headless --path game --fixed-fps 60 res://tests/sacristy_test.tscn
godot --headless --path game --fixed-fps 60 -s res://tests/clockwork_props.gd
```

15 new checks, 36 previous room checks and 6 previous prop checks passed (57 distinct). The new checks also passed with the airborne animation update layered in. The new room test uses actual movement/hand/jump input for pickup, throw, boarding, ride, watch and exit; it positions the gear for a negative activation test before resetting it. The fixture used the actual player, crate, gate, HUD, clock hand, and authored scenes with simplified Room/Block/Zone scripts and stub cosmetics/reward services; the full untouched checkout and physical smartphone tests remain outstanding. OpenGL previews were captured from the engine.
