# Wing II — The Falling Weight and The Wandering Anchor

Two playable rooms extend the six-room Clockwork Nave route. Both use the existing player and props; no new input actions, player atlases or global physics changes. Room 7 now has its own original painted archive backdrop (1536 × 1024); Room 8 has textured foreground materials and an intentionally provisional observatory layout backdrop. Floors, cargo, gate, anchor, seals and lifts are independent from scenery.

## Room 7 — The Falling Weight

Start on an upper gallery. Carry the weight toward its open right edge and use the dotted throw preview to drop it to the lower brass receiver. The crate must cross the shaft in free flight and settle on the plate before the gate latches. Descend to the lower gallery and follow the route to the exit. A hidden watch lies under the initial gallery, rewarding a detour. The left lift is always available, so a missed throw can be recovered: retrieve the cargo downstairs, jump onto the lift and return to the upper gallery. Replay resets puzzle state, but retains the watch. The new archive painting includes distant decorative balconies; only the separately textured foreground stone ledges are solid. A textured portcullis and dark doorway now follow the real gate state.

## Room 8 — The Wandering Anchor (three elevations)

Start on the lower west floor at y=1080. Cast at the lower moon seal to power the west lift, board it and ride to the central west gallery at y=620. Cast at the western moon seal to move a parked anchor along its brass rail to the crossing dock. The ring is not a target while moving. Swing across only once it docks; this is a confirmed traversal, not a proximity trigger. The optional watch is on the central east gallery. Cast at the east seal to return the anchor to its lock and power the second lift; the exit remains closed. Board that lift to reach the upper gallery at y=160, turn left and cast toward its seal. This opens the upper portcullis. Walk west to the exit. Falls and late returns to the bottom floor restore the central anchor route and second lift while preserving the first lift unlock and watch. Replay resets both lifts and the anchor. The preview ends here.

The full observatory painting is still outstanding; attempted generations contained concept-sheet layouts and characters, unsuitable as game textures. No other room painting is reused as its background.

## Design requirements for subsequent rooms

Aim for three or four genuinely accessible elevations in larger chambers, with a mechanism on one floor changing traversal or cargo routing on another. Avoid repeating a single gap with a different theme. Introduce a mechanic in a safe area, then combine it with established abilities in the main puzzle. Use generous docking and swing windows, obvious cause/effect, optional detours, and recovery paths for misplaced cargo or missed casts. Final level art should be original and character-free, with editable floor/prop colliders and separately textured interactables; never ship a concept sheet or character baked into the background. Distinguish gameplay surfaces from distant architecture. Test on a phone before treating presentation as final.

### Room 9 proposal — The Hall of Reflections

Four elevations: an entrance gallery with a rotating mirror; a lower optical workshop with a movable prism; an upper receiver gallery with a lift and a revealed anchor; and a roof-level exit. A beam should be computed from actual mirror orientations and blocked by solid geometry. Use spell-controlled discrete rotations, retrieve/reposition a prism with the hook, then use a lit receiver to change another floor's route. Keep beam feedback visible, no mandatory precision timers, and give the player a reversible reset. This is a design proposal only, not implemented in this update.

## Integration and validation

Level 6's existing preview completion panel connects to Room 7, and Room 7 connects to Room 8. The one-time Wing I Memory Chest and the hub transition are still outstanding, and no new rewards are granted by this branch.

Godot 4.5.1 headless after import:

```sh
godot --headless --path game --fixed-fps 60 res://tests/wing_two_test.tscn
godot --headless --path game --fixed-fps 60 res://tests/long_chain_test.tscn
godot --headless --path game --fixed-fps 60 res://tests/moon_lock_test.tscn
```

28 Wing II checks passed, including both complete input-driven routes, both new lifts, upper spell lock, two persistent watches, replay, and real recovery of a missed weight using the return lift. The late-fall regression injects a late-stage state and exercises the actual player's fade handler. 17 Long Chain and 19 Moon-lock regression checks also passed (64 distinct checks total). Local fixture uses real player, hook ring, crate, gate, pressure plate, lift, HUD and watch scripts; simplified Room/Block/Zone and stub cosmetics/reward services. Full unmodified checkout and phone testing remain outstanding. OpenGL captures of Room 7's normal gameplay camera and both room overviews were inspected; the overview uses a separate test camera, not an in-game feature. The capture-only run is not counted as an input-driven regression pass.
