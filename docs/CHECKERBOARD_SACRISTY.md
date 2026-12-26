# Wing I — Checkerboard Sacristy (Room 3)

One brass plate controls two floors that are never both real. Weight on the plate wakes the **dark bridge** across the chasm and dissolves the **pale shelf** that hangs above it on chains. A heavy stone stands on the shelf; it can be pushed, never carried or hooked. A light crate waits on the counter.

## The puzzle

1. Stepping on the plate drops the stone onto the bridge. Stepping off takes the bridge away, the stone falls, and it returns to its shelf. That is the lesson: something else must hold the plate.
2. The crate comes down with the hook and stands on the plate. The stone now stays on the bridge.
3. She hops over the stone and pushes it back to the first bank, then onto the plate. The stone may shoulder the crate aside, or she can lift the crate first.
4. The stone holds the bridge, so the crate is free to cross. It goes on the raised far plate, which opens the gate.

The tempting mistake is pushing the stone forward: the far plate stands on a step the stone cannot climb. The raised step is why the two weights must trade places.

Nothing is timed. A stone or crate lost in the chasm returns to where it started. From the first bank, a moon orb at the seal on the far pillar sends both weights home; the seal ignores casts from the far bank, so she cannot strand herself.

**Hidden watch:** a stone standing on the far bank uncovers it overhead, and only a jump from the stone reaches it. Bring the stone back across afterwards.

## Construction

`rooms/checkerboard_sacristy.tscn` holds every part and is editable in Godot. `PuzzleCircuit` nodes connect plate to floors and far plate to gate and draw the visible wiring. The floors are `PhaseBlock` nodes. `rooms/sacristy_art.gd` adds painted art only: the six original floor slices form the bridge. The painting had been pressed narrow; `tools/level_art/unsqueeze.py checkerboard_sacristy` gave it its breadth back as `art/clockwork_nave/sacristy_hall.jpg`, 2320 wide, and gave the pit a worn stone rim.

This room has layout number 3 in `progression/stopwatch_records.gd`: old best times restart, earned stopwatches stay.

## Validation

`tests/sacristy_test.tscn` solves the room with real movement, jump, hook, hand and spell input, and checks that the bare pit cannot be jumped, both weights can be recalled, the watch works and replay resets the room.
