# Room 6: The Long Chain

One chain runs through the whole tower, over four wheels, and there is never enough of it.

## How it works
- A scale pan, a swinging ring and the gate hang on the same chain. Whatever is heavier takes chain from what is lighter: loaded pan, ring, gate, empty pan. While she hangs on the ring, the ring is heaviest.
- She is a weight as well. Standing on the pan she sinks, and sees everything else go up.
- The link above the pan can be drawn over the claw on the wall. The bight takes as much chain as the gate needs, and all three have to share the rest.
- Every length is worked out from how much chain is left (`paid`, `bight` in `rooms/long_chain.gd`): 400 units, never more or less.

| Claw | Pan | Pan hangs | Gate | Ring |
|---|---|---|---|---|
| free | empty | up | shut | low |
| free | loaded | on the ground | open | drawn into the bell |
| taken | loaded | half way | open | drawn into the bell |
| taken | empty | up | open | low |

## Ways out
1. **The bight.** Ride the pan down, draw the crate onto it before stepping off. The gate opens, but the ring is gone: the plan that looks right is only half of it. From beyond the claw draw the link over it, then pull the crate off the pan. Up the steps, over the gap, out.
2. **The throw.** Carry the crate up, throw it onto the pan from the far end of the gallery and be on the ring before the chain runs out. It cannot rise while she hangs on it.

Nothing can be locked: a fall ends unharmed on the lower floor, the steps lead up, and the bight can be lifted off again from right under the claw.

## Secrets (spoilers)
- **Watch:** on the ledge below the gallery. Only a pan that stops half way, with her on it, gets there.
- **Over the gate:** a running leap to the ring, let go high, catch the hub of the last wheel in the air. Past the petal and over the bars. It counts as her own way and gives one surprise.

## Making of
`tools/level_art/chain_works.py` makes the form and bare colour of wheels and claw, and takes the engraved skin off the painted bell. The light is live: `effects/forged_relief.gdshader` gives a flat drawing its thickness and turns it under a fixed lamp, `effects/round_bell.gdshader` lays the skin round a turned bell that is hollow below. Both show another side as the view moves past. `effects/distant_bells.gd` lets bells ring far away, at long and uneven intervals (`ambient_bell` in `tools/audio/make_sfx.py`); the ring touches its bell when it is drawn all the way up.

`godot --headless --path . --fixed-fps 60 res://tests/long_chain_test.tscn` plays all of this with real input. `GHOST_ONLY_CHAIN=1` plays only the bight and the way over the gate, for filming.
