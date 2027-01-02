# Ghost Girl Room Builder
## Chamber kit: build a level from pieces
1. In the FileSystem dock duplicate `templates/chamber_template.tscn` into `rooms/` and open the copy. It has a floor, an exit, the player and a backdrop, and can already be finished with F6. `templates/chamber_example.tscn` is a finished sample to take apart.
2. Open the **Ghost Girl** dock (same tab group as the Inspector) and click a piece. It lands in the middle of the 2D view, or beside what is selected.
3. **Wider / Narrower / Taller / Shorter** change the selection by one tile (plates by half a tile). With the chamber's root selected they resize the whole chamber. The outer walls, ceiling, camera and backdrop follow.
4. **Snap** puts the selection on the half-tile grid. To snap while dragging, turn on grid snap in the 2D toolbar and set its step to 32 px once.
5. **Connect**: select switches (plate, moon seal, rune, beam receiver) together with what they work (gate, elevator, updraft, bridge, catapult, phase block, beam emitter) and press it. The wire draws itself and lights up in play. Several switches on one machine must all be on; change the wire's Mode to Any if one is enough. It also has Invert and Latched. Every button supports Undo.

One tile is 64 px. She jumps about two tiles high and clears a gap of about three; five needs a ring, chandelier or bridge.

- Keep pieces as direct children of the chamber. Hooks, portals, beams and elevators only see their siblings.
- Keep the names `Player` and `Exit`.
- **Updraft**: lifts her and loose crates with almost no gravity and holds them just above its top. Line the top up with a ledge. Size, rise speed and what it lifts are in the Inspector.
- **Chandelier**: hooks and swings exactly like a ring. Its position is the ring underneath.
- **Elevator**: stands on the lower floor and climbs `Rise Tiles`. A spell at either landing calls it.
- **Looking glass**: set Facing out of the wall, with the pane on the wall's surface. Two woken panes become one doorway.
- **Moon crystal**: her spell breaks it and frees the weight inside. A crystal wall is the same with nothing inside. See `MOON_CRYSTAL.md`.
- **Moon magic**: hanging weights, clock decks, footholds and lanterns that her spell works. See `MOON_MAGIC_PIECES.md`.
- **Backdrops** fill the chamber without stretching. Use one per chamber. The painted hall takes window rows from `Floors`, in tiles from the top.
- **Block** is the one solid piece for floors, walls, ledges and platforms. Set its Size, choose its **Look** in the Inspector (Checker, Wall, Bricks, Smooth Stone, Quatrefoil, Night Glass) and tick **One Way** for a platform she can jump up through. The older ready-made blocks in `kit/` (floor, wall, ledge, platform, `design_*`) are only kept for the rooms that use them. **Scenery** is not solid.

Pieces live in `kit/`; `tests/kit_test.tscn` plays the sample with real input.

## Working without the kit
1. Open game/project.godot in Godot. If the Ghost Girl dock is not visible, enable Ghost Girl Room Builder under Project → Project Settings → Plugins.
2. Open a room from res://rooms/ or duplicate res://templates/room_template.tscn into rooms/ using the FileSystem dock. Open the duplicate and use F6 for a local playtest.
3. Insert a prefab from the Ghost Girl dock, or drag its .tscn from res://props/ into the 2D viewport. The dock inserts near the selected object (or at 200,200), selects it and supports Undo. Move it with the usual Godot tools.
4. Select the object's root in the Scene tree. In the Inspector edit its exported parameters, not the generated child collision dimensions. A collision preview is synced to the parameters for blocks, zones, gates, plates and bridges. The tool-only visual guides never appear during play.

## What is editable
- Player root: Movement, Rose Hook, Object Handling, Moon Spell, Presentation groups, visual scale, sound gain and particle toggle. Its native collision, visuals and camera children are editable in the shared scene. Animation frames remain assembled by the runtime atlas script. These are per-scene overrides. Change the shared player.tscn for default changes across levels.
- **Your own picture on a piece:** put the picture in `art/`, select the piece and drag the picture onto its texture slot in the Inspector. Blocks and phase blocks have Surface Texture with Texture Size (how wide one repeat is; 0 stretches it), scenery (window, column, arch, candles, lace, moonlight) has Picture. Gates, plates, crates, lifts, hook rings and mushrooms have their own slots. Clear the slot to get the painted look back. To change every block of a kind at once, set it in the prefab scene instead of in the room.
- Block: Size, Look, One Way, Surface Texture, Texture Size and Texture Tint. Use a Sprite2D or TextureRect for painted backgrounds.
- Gate: Height, Plate NodePath, Animation Duration, Bars Texture.
- Plate: Width, Surface Texture; Crate: built-in mass, Friction, Bounce, Surface Texture.
- Hook ring: Chain Length, Ring Texture, Chain Texture (defaults prefer user's silver PNGs when present).
- Lift: Lower Y, Upper Y, Travel Seconds, Dwell Seconds (standard lift), Deck Texture, Initially Powered; recallable lift Auto Depart On Board.
- Rune: Unlocked; Bridge: Length and Initially Powered; router: initial Upper route.
- Catapult: launch players/cargo, velocities, width, power state; approximate trajectory guide in editor, actual flight depends on physics.
- Hidden stopwatch: watch ID, reveal range, trophy qualification settings, optional proximity reveal for custom rooms. Preview is visible only in editor.
- Atmosphere: existing exported mist sources, light locations, colors, intensity and opacity.
- HUD: Next Room, Fade In/Out Seconds and Fade Color.
- Animated scenery: native Sprite2D with any texture, spin, sway, drift and flicker; use Z Index and Modulate for depth. Motion runs in play mode only.
 
## Connect a puzzle without writing code
Open res://templates/circuit_example.tscn: its room root has only the generic Room controller. Select Rune → Node → Signals → illuminated, connect to Bridge.materialize (select advanced/existing method). Select Plate → changed and connect to Gate.set_open; alternatively set Gate's Plate NodePath, not both. MoonRune also exposes unlock/lock; Gate open_gate/close_gate; Bridge materialize/dematerialize, Lift enable_lift/disable_lift, Catapult enable_catapult/disable_catapult. Keep the required Player and Exit names in generic rooms. For a permanent rune gate use illuminated → open_gate. Test with F6.

## Limits
217 existing prop/player nodes migrated to reusable scenes with existing names and instance overrides. Scripts still implement physics, animations, save data, room-specific circuit logic and HUD construction. Existing custom-painted scenery often follows specific node positions or has baked geometry; moving collision geometry cannot repaint a picture. For those rooms, use a larger source painting or replace the scenery with individual Sprite2D nodes. The new scenery prefab helps future rooms use separately movable art. Most specialized controller connections and hardcoded optical coordinates have not yet been converted; do not rename puzzle nodes or delete required nodes without updating that controller. Existing art and saved data formats are unchanged. Godot editor and full gameplay tests are required before merging.

Custom rooms do not automatically enter the campaign picker or the fixed twelve-room trophy collection; those registries must be expanded for new campaign content. The editor plugin supports insertion and selection, not a bespoke node graph editor. Use Godot's existing Node/Signals interface for wiring. Runtime generated presentation remains for specialized rooms.

## Ranged moonlight
The default player spell range is 720 world units. The Inspector supports custom range and directional spell aim (cursor/pad); neutral aim fires horizontally. The Repeatable Spell Receiver prefab emits `activated` on actual projectile contact. Connect it to a mechanism's public methods with Godot Signals. Existing MoonRune remains a one-use target. Solids block spells. Legacy seals, mirrors and daily relays now use the same receiver protocol, and recallable lifts/clock hands have fixed landing crystals. A cast aboard a powered docked lift/clock directly commands the deck instead of sending a stray projectile. Physical prerequisites (weights, sockets, hook crossings, optical circuits) remain mandatory. Ranked daily times from earlier spell versions may not be directly comparable; no backend data is reset.
