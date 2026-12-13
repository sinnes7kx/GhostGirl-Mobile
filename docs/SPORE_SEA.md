# The Spore Sea

Open **Pause → Room preview → 16 · The Spore Sea**. Walk to the violet rune on the casting ledge and summon with **R** or the moon button. The first mushroom bounces the released stone into the plate and opens the passage. The second mushroom carries the player up to the exit balcony. Use **F1** or the circular-arrow button for another attempt. **Next room** appears after a clear. Each room has a saved personal best.

The clock shows active physics time and the saved personal best. Pauses and scene transitions do not advance it. The five Spore rooms are campaign rooms and use the existing ghost-race clock and records. The wing also opens from campaign Continue.

Edit the native room scene for the camera zoom, mushroom launch impulses, pressure plate, balcony, and the cavern painting. The Gothic and Aztec lifts share a 300-pixel deck and an authored one-way collider with its top at y=0. In each room, use the same y coordinate for the deck's dock and the adjacent floor. Keep the 300-pixel shaft clear at the walking surface.

The `DistantSpores`, `NearSpores`, and `CapLight` nodes in the Spore Sea scene control the ambient particles and mushroom emission. The gate retracts into the threshold between the fixed `GateFrame` tracks. Each room’s `biome` Inspector property controls the title plaque colors.

## The five-room Spore wing

1. **The Spore Sea** teaches the stone bounce and powered player spring.
2. **Glasscap Steps** uses a dropped moonstone to power a cube catapult before the player chains two springs.
3. **Prism Sluice** jumps between beam breaks, then uses a vent to lift a hand-placed cube into a raised socket.
4. **Velvet Reversal** launches cargo away from whichever half of the fork cap receives the stone. Both receivers must be fed. A wind-driven hook ring offers a fast transfer between banks.
5. **The Mycelium Heart** asks one stone to stop a beam and bounce into a raised socket before the player crosses the rift.

The later spring pads preserve their initial momentum. Steering against the flight can trim the arc, and steering with it restores launch speed. The darkening paintings use progressively stronger displacement, drifting spore fields, and gill glints.
