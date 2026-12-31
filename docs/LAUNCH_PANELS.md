# Launch panels and painted fittings

Owner request: "remake the catapult into looking like an actual thing that shoots", more Portal 2 than medieval, and replace drawn shapes with real art.

## The launch panel
A flush enamel plate, hinged on the side it throws towards, over a sunken tray with two rams, a spring and hoses. An original design in the game's violet, bone and brass; no Portal artwork is used.

| State | What it looks like |
| --- | --- |
| Off | lamps dark, enamel dull |
| Ready | plate flat, lamps breathing violet |
| Loaded (her, a crate) | plate pressed down, lamps gather to warm gold, a soft click |
| Launch | plate thrown open in 0.05 s, white flash, dust, bang and hiss, a small camera kick when it throws her |
| Settle | it rattles, then sinks back on its rams (about one second) |

The arrows on the panel point the way it throws; a negative horizontal velocity mirrors it. Panels that take crates have an eye on a curved arm: the lens sits exactly where the moon ray arrives (0,-66).
The weight catapult is a pressure pad joined by a line to a launch panel.

**Unchanged:** launch velocities, the tick the launch happens in, detection areas, collision, exports, node names, signals and saves. There is no wind-up delay: the anticipation happens while the panel is loaded, because the puzzles depend on the timing of the cast.

- `props/launcher_motion.gd`: pose and lamps over time (pictures only)
- `art/launcher_paint.gd`: draws the panel, pad and eye; also used by the editor preview
- `audio/feedback_launcher.wav`, `feedback_launcher_arm.wav`: made by `tools/audio/make_sfx.py`

## Making the pictures
    blender -b --factory-startup -P tools/level_art/launcher.py -- WORK_DIR gpu
    py -3.14 tools/level_art/launcher_paint.py WORK_DIR

These are **3D renders with a scripted paint-over**, the method already used for the pit spikes. They are not hand-painted.

## Painted fittings
`art/fittings.gd` holds the shared pieces that replaced circles and lines.

| Was drawn with code | Now |
| --- | --- |
| Moon rune, moon switch, moon target; seals in Long Chain, Moon Lock and wing two | rendered seal medallion with a glowing crescent |
| Moon router | the Hall's painted mirror frame and blade |
| Moon emitter, light bridge projector | the Hall's painted lamp head |
| Moon bridge | painted silver railing |
| Lattice, lift rails, guide rails, rune posts, hook beam | painted gate bars |
| Wall catwalk railing | painted balustrade |
| Chandelier wheel and rods | rendered hoop, painted bars |
| Rose window, orrery | rendered tracery, hoops and moons |

## Still drawn with code
- Beams, glows, dust, sparks and other light: kept on purpose
- Circuit wires and the light conduits of Borrowed Light
- The pendulum's pivot, the looking-glass surface and its editor preview (portal work), the Seamstress backdrop
- Boxes, arrows and labels that only show in the editor

## Checks (31 December 2026, Godot 4.7.1, Windows)
Passed: launcher 10, ancient reliquary 28, lucid mechanisms 8, spore wing 52, kit 18, feedback 64, campaign progression 102, all rooms smoke 118. New look seen in a real window in nine rooms.
Not checked: a phone, the editor previews, and the kit-only pieces (emitter, light bridge, lattice, echo dial, chandelier) by eye.
