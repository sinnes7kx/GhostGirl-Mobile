# Wing II — The Falling Weight and The Wandering Anchor

Two playable design prototypes extend the six-room Clockwork Nave route. Both use the existing player and props; no new input actions, player atlases or global physics changes. The backgrounds are temporary original procedural layout art, not final painted environments. Reuse shared stone, crate, ring, and plate textures as foreground materials only.

## Room 7 — The Falling Weight

Start on an upper gallery. Carry the weight toward its open right edge and use the dotted throw preview to drop it to the lower brass receiver. The crate must cross the shaft in free flight and settle on the plate before the gate latches. Descend to the lower gallery and follow the route to the exit. A hidden watch lies under the initial gallery, rewarding a detour. The left lift is always available, so a missed throw can be recovered: retrieve the cargo downstairs, jump onto the lift and return to the upper gallery. Replay resets puzzle state, but retains the watch.

## Room 8 — The Wandering Anchor

Cast toward the western moon seal to move a parked anchor along its brass rail to the crossing dock. The ring is not a target while moving. Swing across only once it docks; this is a confirmed traversal, not a proximity trigger. On the east bank, cast toward the second seal to return the anchor to its lock and open the exit. The player can retry a missed swing without a time limit. A second watch is optional. Replay restores the parked ring and retains the watch. The preview ends here.

## Integration and validation

Level 6's existing preview completion panel now connects to Room 7, and Room 7 connects to Room 8. This is provisional progression: the one-time Wing I Memory Chest and the hub transition are still outstanding, and no new rewards are granted by this branch. Existing HUD, player, mechanics and assets are unchanged.

Godot 4.5.1 headless after import:

```sh
godot --headless --path game --fixed-fps 60 res://tests/wing_two_test.tscn
```

The 24 checks exercise both complete input-driven routes, room links, no premature exit/anchor activation, two persistent watches, replay, and real recovery of a missed weight using the return lift. Local fixture uses real player, hook ring, crate, gate, pressure plate, lift, HUD and watch scripts; simplified Room/Block/Zone and stub cosmetics/reward services. Full unmodified checkout and phone testing remain outstanding. OpenGL captures of four gameplay stages were produced; the separate graphical regression run was stopped during the final recovery sequence after captures, rather than counted as a complete pass.

For preview capture, set GHOST_GIRL_CAPTURE_DIR to an existing directory and run the test in a graphical Godot session. Final background paintings and a visual polish pass are separate tasks.
