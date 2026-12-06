# Ghost Girl Room Builder
## Quick start
1. Open game/project.godot in Godot. If the Ghost Girl dock is not visible, enable Ghost Girl Room Builder under Project → Project Settings → Plugins.
2. Open a room from res://rooms/ or duplicate res://templates/room_template.tscn into rooms/ using the FileSystem dock. Open the duplicate and use F6 for a local playtest.
3. Insert a prefab from the Ghost Girl dock, or drag its .tscn from res://props/ into the 2D viewport. The dock inserts near the selected object (or at 200,200), selects it and supports Undo. Move it with the usual Godot tools.
4. Select the object's root in the Scene tree. In the Inspector edit its exported parameters, not the generated child collision dimensions. A collision preview is synced to the parameters for blocks, zones, gates, plates and bridges. The tool-only visual guides never appear during play.

## What is editable
- Player root: Movement, Rose Hook, Object Handling, Moon Spell, Presentation groups, visual scale, sound gain and particle toggle. Its native collision, visuals and camera children are editable in the shared scene. Animation frames remain assembled by the runtime atlas script. These are per-scene overrides. Change the shared player.tscn for default changes across levels.
- Block: Size, Look, Surface Texture and Texture Tint. Use a Sprite2D or TextureRect for painted backgrounds.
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
