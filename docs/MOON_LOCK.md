# Room 5: Moon-lock Conservatory

A lock, as on a canal. Moonlight wakes the moon, and the moon draws the tide.

## How it works
- Moonlight on the gem turns the tide. The moon in the great window fills and wanes with the water, so it always shows how high it stands.
- The first basin follows the moon. The second is joined to it by a sluice, and keeps whatever water it was given while the sluice is shut.
- The sluice is only up while something rests on the plate by the gem.
- Rafts and the crate float. She cannot swim: caught by the water she wakes at the start, and the tide stays as it is.

## The intended way
1. Turn the tide: the first basin fills. It is now too wide to cross, and the second is still dry.
2. Stand on the plate until the second basin is full, then step off. The sluice shuts the water in.
3. Turn the tide again. The first basin empties and its bed is a road; the ledges lead up the lock.
4. The far raft and the crate have floated up. Take the crate over the raft to the gallery and set it on the plate. The gate opens.

The gem is out of reach from the lock, so both waters must be set right before she goes. Nothing can be locked: the first raft lifts her back to the bank (moonlight works directly while she stands on it), and ledges lead out of either basin. A crate thrown past the gate comes back.

## Secrets (spoilers)
- **Watch:** in the cave under the first bank, at low tide.
- **Over the gate:** a leap from the top of the lock reaches the high ring, the swing lands on the gallery without any water, and the next ring carries her over the shut gate, past a hidden petal. It counts as her own way and gives one surprise.

## Making of
`rooms/moon_lock.gd` holds the rules; `props/tide_basin.gd`, `tide_raft.gd` and `sluice_door.gd` are reusable. `tools/level_art/moon_conservatory.py` makes the painting: the sky of The Weighed Door behind forged tracery, the arcade of the clock hall below. It also cuts moon, gem, rafts and sluice. Nothing is stretched.

`godot --headless --path . --fixed-fps 60 res://tests/moon_lock_test.tscn` plays all of this with real input, and the short cuts that must fail. `GHOST_ONLY_LOCK=1` plays only the two ways out, for filming.
