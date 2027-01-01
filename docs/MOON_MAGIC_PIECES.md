# Five more uses for her spell
All in the Ghost Girl dock under *Moon magic*. Amethyst always means that moonlight does something there. Breaking crystal is in `MOON_CRYSTAL.md`.

| Piece | What her spell does | Inspector |
|---|---|---|
| Hanging weight `kit/hanging_weight.tscn` | Breaks the amethyst link: the weight falls | Contents, Chain Length, Cuttable, Recallable |
| Weight on a rail `kit/rail_weight.tscn` | On the weight: pushes it one stop the way the spell flies. On the link: cuts it | Stops (tiles from its position), Start Stop |
| Clock deck `kit/clock_deck.tscn` | Freezes the moving deck; again sets it going | Width, Travel (tiles), Period, Phase, Frozen |
| Crystal foothold `kit/crystal_foothold.tscn` | Grows a ledge out of the wall, for the rest of the attempt | Grows, Length |
| Moon lantern + Lantern order `kit/moon_lantern.tscn`, `kit/lantern_order.tscn` | Lights a lantern. Out of turn, all go out | Emblem; Lanterns, in the order they must be lit |

**Rules**
- **Where she stands decides what she hits.** The spell takes the straightest shot within 35 degrees. Level with the weight she pushes it; level with the link she cuts it. Put a ledge at the link's height (feet about 66 px below it).
- Nothing has a time limit. A frozen deck waits until she casts again.
- Nothing gets lost. Out of a pit a weight returns to its chain; a spell on the loose end calls it back from anywhere but a plate it is pressing.
- A falling weight passes her instead of crushing her, and is solid once she has stepped out of it.
- On a clock deck she casts ahead at the boards. With a heavy block right in front of her hands the spell works the deck directly (`Room.try_boarded_spell`).
- Footholds and clock decks can be jumped up through. A foothold also catches what falls on it.
- The frieze shows the order from left to right, with one flame more for each.
- All of them are sources for **Connect**.

Pictures are existing paintings, drawn by `kit/moon_paint.gd`. Crystals are baked into meshes once, not cut again every frame.

## The Lamplighter's Loft (campaign, room 21)
`rooms/lamplighters_loft.tscn`, 36 x 21 tiles, three floors around a shaft. It comes last, after The Mycelium Heart: wings are counted by position in `StopwatchRecords.ROOMS`, so a room put earlier would shift their rewards. Its medal times are provisional, and it has no hidden watch yet.

Grow two footholds to climb, and a third to cross the shaft. Push the weight along its rail over the opening in the floor, cut it from the pedestal, and it lands on the plate two floors below the loft and wakes the elevator. A curb keeps a weight that was cut too early from being shoved in by hand. The frieze in the loft shows rose, moon, cog: one lantern on each floor. The last one opens the gate.

## The Stilled Hour (prototype, not in the campaign)
`rooms/prototypes/stilled_hour.tscn`, 30 x 20 tiles. Freeze the ferry under the weight, cut the weight from the ledge, let the ferry carry both of them over, freeze it at the far side and shove the weight onto the plate. Upstairs a rising deck and a foothold lead to the exit.

## Test
`tests/moon_magic_test.tscn` plays both rooms with real input, and the mistakes. `-- --part=loft|loft_errors|hour|kit` runs one part; in a window `--shots=<folder>` saves pictures. Not tried on a phone.
