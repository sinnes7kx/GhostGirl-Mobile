# Wing I — Lantern Bride (Room 2)

What the lantern lights is real; what it leaves is a memory. Bridal lace bears weight, and the ring over the chasm can be hooked, only inside the lantern's circle. Carrying it takes both her hands, and a hook needs one.

## The puzzle

1. **See it.** The lace beside the lantern is solid from the start. Carried to the very edge, the light still does not reach the ring.
2. **Let go of it.** From the near lace she throws the lantern into the dark. Its own light wakes the lace that catches it, and the lace she stood on is gone. The ring is now real and her hands are free.
3. **Send for it.** On the far bank the light is behind her. The Rose Hook reaches back across the chasm and brings it over; the way back fades.
4. **One light, two candles.** The gate opens while both altar candles burn. No place on the floor reaches both, and neither does the low lace. Left on the high lace, the lantern holds up its own floor and lights the two.

The tempting mistake is throwing the lantern straight across, as the gate seems to ask: then nothing lights the ring.

Nothing is timed. A lantern lost in the chasm comes back on whichever bank she stands on; if she falls while it is beyond the chasm, both begin again together. From the first bank a moon orb at the seal on the column calls it home.

**The clever way out:** the silver ring by the gate needs no light and carries her over the bars, past a hidden petal. The first time also gives a random piece from the Memory Chest. Solving the room with both candles gives the mannequin's own gown (`dress_bridal`). **Hidden watch:** carry the light the wrong way first, back to the mirror.

## Construction

Everything is placed in `rooms/lantern_bride.tscn` and editable in Godot. New pieces, reusable in any room:

- `puzzle/lantern_light.gd` – child of a crate; `radius` is the reach of its light.
- `puzzle/lace_block.gd` – a one-way floor that is solid only in that light and stops what lands on it.
- `puzzle/lantern_ring.gd` – a hook ring that exists only in that light, and lets go of her without it.
- `puzzle/candle_sconce.gd` – burns while a steady lantern is near; works as a `PuzzleCircuit` input.

`tools/level_art/lantern_bride_props.py` cuts the lace, candles and flame out of the room's own painting. That painting had been pressed narrow; `tools/level_art/unsqueeze.py lantern_bride` gave it its breadth back as `art/lantern_bride/hall.jpg`, which is why the hall is 2180 wide.

Distances are tuned together. Moving a lace, ring or candle, or changing `radius`, can open a shortcut; `tests/lantern_art_test.tscn` tries them all.

This room has layout number 3 in `progression/stopwatch_records.gd`.

## Validation

`tests/lantern_bride_test.tscn` solves the room from the spawn with real input and takes the clever way out. `tests/lantern_art_test.tscn` covers light, recoveries, throws from every spot, and the shortcuts that must fail. Film the solution with `GHOST_ONLY_BRIDE=1` and `--write-movie`.
