# Room 4: Second Hand

Midnight opens the door. A small dial above it has always shown both hands at twelve.

## How it works
- Moonlight on the gem at the axle, or on the rose window that crowns the dial, turns the long hand a quarter, clockwise. She may ride its deck; from the deck the spell works directly. A second beam during a turn is remembered.
- The hour hand only comes along while the cog lies on the axle up in the gallery, and then it turns **against** the long hand. Without the cog it shivers and stays.
- The clock starts at III on the hour hand and IX on the long hand. With the cog always out, the hour never changes; with it always in, the two hands never meet at twelve. The cog has to be put in for one turn, and taken out again.
- Each hand at XII lends the numeral half its light. When both are there the bell tolls and the gate is free for good.

## The intended way
1. Leave the cog below the gallery, jump on the deck, cast: up to XII. Jump left to the gallery.
2. Draw the cog up with the Rose Hook and set it on its axle. Cast once: long hand to III, hour hand to XII.
3. Take the cog out. Cast twice: the long hand comes round to IX.
4. Drop down, board, cast. Midnight strikes while she stands on top of the clock; jump to the far bank and leave.

The cog can also ride up beside her on the deck. The clock may be turned from either bank, the gallery or the deck. A fall sends her to the start and a lost cog to its place; nothing can be locked.

## Secrets (spoilers)
- **Watch:** when the long hand points down at VI, the watch below the dial shows itself. Jump from a broken bank onto the deck; the next turn carries her up again.
- **Over the gate:** from the deck at XII a leap reaches the high ring, and the swing clears the closed gate, past a hidden petal. It counts as her own way and gives one surprise.

## Making of
`props/clock_hand.gd` is the clock (quarters, coupling, deck), `rooms/second_hand.gd` the rules, `rooms/second_hand_art.gd` light only. `tools/level_art/clock_hands.py` makes the hands and cuts deck, dial and stone banks from paintings already in the game; the banks lie over the clock, so the hand passes behind them. `toll` and `tock` come from `tools/audio/make_sfx.py`.

`godot --headless --path . --fixed-fps 60 res://tests/second_hand_test.tscn` plays the solution, the watch, both ways of raising the cog, mistakes and the way over the gate with real input. The same test proves that neither shortcut with the cog works. `GHOST_ONLY_CLOCK=1` plays only the two ways out, for filming.
