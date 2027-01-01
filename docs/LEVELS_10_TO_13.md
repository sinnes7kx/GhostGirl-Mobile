# Levels 10 to 13, rebuilt
Bigger rooms on two or three floors, each around one idea. All are kit chambers, so every piece can be moved in the editor. Names, order, saved progress and watch ids are unchanged. Spoilers below.

| Level | Size (tiles) | The idea |
|---|---|---|
| 10 Moonwoven Passage | 38 x 22 | The only way up is down |
| 11 Cathedral of Borrowed Light | 44 x 21 | Give the light back after crossing |
| 12 The Ancient Reliquary | 34 x 21 | Add the stone to rise; take it away to rise again |
| 13 Beyond the Violet Veil | 40 x 21 | Stand on your own spell |

**10.** One seal weaves the floors of the west tower and unravels those of the east tower, and back. Walk over, cut the weight, unravel the floor under it: it drops onto the gate's plate. Then fall through the portal. Every fall throws her higher in the other tower, where a woven floor catches her from below. Third landing: the exit. One fall more, from the exit floor: the watch.

**11.** The road of light runs through the looking glass and she can walk along it, out of another glass. From the pulpit the crown's glass is in reach; carry the weight back down and along the road to the crown. The gate also wants the light, so across the gap she sends it into the light well. Afterwards the road leads in there too, to the watch.

**12.** The heavier deck of the scales sinks. The seal hooks a stone onto the east deck and lifts her in the west. The crystal on the crown holds a weight; leave it on the west deck. Then stand on the east deck and take the stone away. The watch is behind the second crystal.

**13.** Conjure (R, right mouse button or the spell button on a phone) a moonstone through the bars onto the plate. Use the next as a step while it hangs. The wind lifts stones but not her, so ride one up. Drop the last down the well: it flies up onto the high plate. The watch is on the ledge halfway up.

## New and changed pieces
- `kit/balance_scale.tscn`, *Balance scale*: two decks on one chain. She weighs 1, a crate 1, carrying counts for both, the winch stone 3, and the left deck itself 0.5. Connect a seal to hook the stone on.
- `kit/backdrop_moon_garden.tscn`, *Moon garden*: living backdrop. Floors, Night and Stone (colours), Petals and Fireflies are in the Inspector. Its layers are painted by `tools/paint_moon_garden.py`.
- Moon bridge: **One Way** lets her rise through it and land on top.
- Looking glass: **Starts Open**. Gate: **Bars** stop her, crates and the hook, but not moonlight or a conjured stone.
- Portals also carry conjured stones.

## Tests
`moonwoven_test`, `borrowed_light_test`, `ancient_reliquary_test`, `lucid_grove_test` play each level to its exit with real input, its watch, and the usual mistakes. In a window `-- --shots=<folder>` saves pictures. They share `tests/level_driver.gd`. Each room has a new layout number, so best times restart while earned stopwatches are kept. Medal times are first guesses. Not tried on a phone.
