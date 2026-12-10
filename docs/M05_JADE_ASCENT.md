# M05 follow-up — Jade Ascent

A separate development-only room in Sunken Ziggurat, authored as native Godot nodes. Open rooms/prototypes/jade_ascent.tscn and press F6. Two physical stone sockets retain their charges in order. The second charge powers a bidirectional lift and unlocks the upper moon seal. Board the deck, ascend, cast moonlight at the seal, then use the ring to swing across the 300-unit gallery gap and walk through the gate. If a crossing is missed, the lower gallery catches the player; cast at the bottom landing receiver to recall the lift and try again. No deadlines, extra text hints, network dependency, campaign insertion or new rewards. F1 resets the entire room. The crossing flag drives visual guidance and diagnostics, not an invisible exit requirement; the actual gate and geometry determine access.

## Presentation
Jade socket illumination grows during the existing 0.30-second settling interval; an out-of-order settled stone glows amber. The two chimes use existing audio. The lift, seal and ring have stage-dependent glow beacons. The original painted Aztec props are reused. The scene uses provisional masonry and stone materials with editable architecture; it is not a finished painted environment. No checkerboard, arbitrary cogs, SVG additions or reused full-room painting. A dedicated original backdrop and actual visual signoff remain required before campaign inclusion.

## Evidence
Base reviewed: main eaad7b599ebb4de491ae83a9c8d9c1d25562fe81. Actual Godot 4.5.1.stable.official.f62fdbde1: import passed; 16/16 headless and 20/20 graphical checks (4 screenshots) with zero failed assertions. Real movement/hand/spell/hook/jump actions solve the room from spawn, deliberately fall, recall the lift and ride again; no teleportation or forced gate/solve. F1 requests a real scene replacement, which resets all state. Records and owned cosmetics are unchanged. All five new scene/script/test blob hashes match the locally tested files. The engine runs used the earlier uploaded project archive with M03 artwork and the F1 binding applied; not a fresh checkout of latest main. Its older HUD retains the level title, whereas merged main uses the timed title animation. Graphical runs used Mesa llvmpipe with GL Compatibility and Dummy audio; not a mobile performance test. Fresh CI and owner review remain outstanding.

Run:
    godot --headless --path . --fixed-fps 60 res://tests/jade_ascent_test.tscn

Set GHOST_JADE_CAPTURE to an existing directory and run the same fixture in graphical mode for actual captures. Use disposable user data. Offline ghost races are unaffected; server development is deferred at the owner's request.
