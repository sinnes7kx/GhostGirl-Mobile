# Atmospheric lighting — initial integration

Two CanvasItem shaders approximate soft volumetric moonlight and drifting smoke in the GL Compatibility renderer. They share a small noise texture, do not read the screen texture, and do not alter collisions, input, or character artwork. This is a 2D approximation, not physical volumetric scattering or occlusion.

All eight puzzle scenes have an Atmosphere node. The world-space light positions, ray strength/spread, fog floor, and smoke tint/opacity are per-scene exported parameters. The effects render above gameplay and below the HUD (explicit layers 1 and 2). Disable the Atmosphere node's enabled property for comparison. Light positions are initial art-direction estimates; no final per-window occlusion masks or performance profiling yet. Lantern-dependent darkness is unchanged, and the lantern room uses particularly low intensity to protect the puzzle.

This draft PR still needs graphical engine review of the final shader revision, phone performance testing, and per-room light placement polish. It builds on the Wing II art branch (PR #15); it does not include the later illustrated architectural concepts.
