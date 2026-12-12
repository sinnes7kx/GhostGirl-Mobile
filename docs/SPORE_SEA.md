# The Spore Sea

Open **Pause → Room preview → The Spore Sea**. Walk to the violet rune on the casting ledge and summon with **R** or the moon button. The first mushroom bounces the released stone into the plate and opens the passage. The second mushroom carries the player up to the exit balcony. Use **F1** or the circular-arrow button for another attempt.

The clock shows active physics time and the saved personal best. Pauses and scene transitions do not advance it. The Spore Sea stores a local practice record. Campaign rooms use the existing ghost-race clock and records.

Edit the native room scene for the camera zoom, mushroom launch impulses, pressure plate, balcony, and the cavern painting. The Gothic and Aztec lifts share a 300-pixel deck and an authored one-way collider with its top at y=0. In each room, use the same y coordinate for the deck's dock and the adjacent floor. Keep the 300-pixel shaft clear at the walking surface.

The `DistantSpores`, `NearSpores`, and `CapLight` nodes in the Spore Sea scene control the ambient particles and mushroom emission. The gate retracts into the threshold between the fixed `GateFrame` tracks. Each room’s `biome` Inspector property controls the title plaque colors.
