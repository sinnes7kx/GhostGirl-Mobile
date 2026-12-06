# Room art alignment and background clockwork

Lantern Bride and Checkerboard Sacristy had vertically stretched two-panel source artwork. New 1600×820 textures restore approximate source-panel proportions around the existing floor baseline at y=620 while retaining horizontal gap registration. Dark ceiling/foundation fades fill the unused space. Gate height changes from 310 to 220 to fit the corrected doorway. Camera framing changes only in these two rooms. Floor, pit, plate, ring, spawn and exit coordinates remain unchanged.

Seven painted puzzle backdrops use unit-scale TextureRects with explicit world-space sizes and aspect-preserving modes. The archive and bell tower use centered aspect-cover cropping; platforms remain separate. Original images are retained. The Moon-lock painting remains provisional.

Seamstress now has an editor-visible aspect-fit attic painting; character and mirror placements use the fitted rectangle. Wing II LayoutArt adds a guarded editor-only preview of the procedural observatory and textured floors. Wandering Anchor still needs a finished original observatory painting. Both rooms are directly accessible using Pause > Room preview > Open selected room. Preview navigation does not grant rewards. The Parlour returns to the room from which it was opened.

Second Hand has three separate cog textures with fixed occlusion masks and reconstructed wheel silhouettes. After the gear puzzle is activated, the wheels rotate at different speeds, with the middle wheel rotating in the opposite direction. Decorative wheels are not physics objects; the original clock hand and gameplay mechanism are unchanged.

Validation: standalone Godot 4.5.1 OpenGL fixture checked all three new painting sizes, three unit-transform wheel rectangles, changed rendered pixels (2,204 sampled pixels), unchanged pixels outside wheel rectangles, and unit backdrop transform: nine checks passed. This is not a full-repository import, editor preview test, or puzzle regression test. Integration and phone testing remain outstanding. Reconstructed cog artwork and dark ceiling fills are a first art pass.
