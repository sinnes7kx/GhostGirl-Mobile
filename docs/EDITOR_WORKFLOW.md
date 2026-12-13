# Editing Ghost Girl in Godot

Open root project.godot. These are live runtime resources, not mockups. All 73 restored assets committed on main at a803bc70bf6fd362f3420d2d75283b04e00621e8 are incorporated without altering bytes.

| Edit | Open | In Godot |
|---|---|---|
| Menu painting and hitboxes | ui/landscape_menu.tscn | Reference / Canvas / Painting → Texture. Select Start, Wardrobe, BestTimes, Settings, Shop or Leave → Layout position and size. |
| Menu petals and mist | same scene, root LandscapeMenu | Inspector: Petal Count, Animated Mist, Alternate Painting. |
| Player animation poses | player/player.tscn | Visuals / AnimatedSprite2D → Sprite Frames. Click shared player/ghost_girl_frames.tres to open SpriteFrames panel. Edit frame order and speed. |
| Accessories | player/player.tscn | CosmeticAccessories → Inspector groups for headpiece, wings, companion and trail. Adjust normalized frame anchors, widths, floating offset/bob, lifetime and spacing. |
| Rooms | rooms/*.tscn | 2D editor: move platforms and interactables, edit exported parameters. |

The approved menu painting has labels and decoration baked in. Moving a hitbox alone will not move its painted label. Change the artwork or its layout together if needed. Source size 1672×941. Scene-owned hitbox positions are used at runtime; scripts preserve aspect ratio and signals.

The shared SpriteFrames resource contains 22 existing animations, eight frames each, using the original atlas cells. Runtime no longer replaces an assigned SpriteFrames resource. Wardrobe mirror uses the same default resource. Motion logic still owns animation switching, distance-driven gait, frame-triggered actions and foot alignment. Keep eight frames and run tests after edits. No new character art or physics changes.

First scope only. Settings, pause, records and collection widgets are still partly script-built. Later migrate scene-by-scene, along with editable layered props and cosmetic attachment previews. CI tests runtime scene and verifies moved hitbox survives setup. Actual editor/device review remains pending.

## Settings and pause scene migration
The original settings and pause paintings and their real controls are now authorable in `ui/settings_menu.tscn` and `ui/pause_menu.tscn`. Open either in Godot's 2D editor. Under Canvas select Painting to edit the texture, MasterSlider/MusicSlider/SFXSlider to position the audio rails, the matching Value labels to change their layout, TutorialsToggle/TutorialsValue to position the toggle, and the named action buttons to move the click regions. The root Inspector exposes Toggle Off Shift for the Off label's horizontal travel. MoreControls is an actual optional root child used only from the in-game settings. Both main-menu and in-game settings reuse the same scene. Audio preference persistence, tutorial signals, focus and existing native-control styles are wired in script; runtime styles still apply the approved rose/rail textures. Baked labels must stay aligned to their artwork. The advanced controls page, records, wardrobe collection and other runtime-generated widgets have not yet been converted. Existing 73-asset hashes remain unchanged. The new tests assert that modified node rectangles and label positions survive runtime binding and that audio saving works. Actual editor interaction and fresh CI remain to be verified.

## Wardrobe and collection scene migration
Open `ui/wardrobe_menu.tscn` for the actual carousel, its five card hitboxes, arrows, backing, item icon and dynamic labels. The Carousel node's Inspector contains the five painted category textures, slide distance and duration; moving the Current strip preserves its authored resting position. Open `ui/wardrobe_collection.tscn` to edit the background, content area, category filters, scroll container, mirror panel and status. Edit `ui/cosmetic_card.tscn` once to change every generated item card's icon size, row/container layout, text and action buttons. Runtime supplies item data, tint and ownership and changes the rarity border; template appearance remains the source. Open `ui/wardrobe_mirror.tscn` to inspect the shared animated character and its accessories. Root Inspector exposes normalized body/hook/spell anchor and size settings. The actual live preview still uses the same SpriteFrames and cosmetic attachments as gameplay. Existing item IDs, saves, odds, prices, painted assets and mechanics are unchanged. No new dress skins or new SVGs. Baked carousel paintings still need corresponding artwork edits when moving their hitboxes. Empty-state and restore rows, parlour navigation, records and advanced controls remain partly constructed in code. Tests verify authored scene identity, runtime retention of edited geometry and no ownership mutation. Fresh CI and editor review pending.

## Room scenes and Spore props

All twelve campaign rooms and the Lucid and Spore previews use the editable ui/room_hud.tscn instance. Open ui/room_hud_bar.tscn to move Pause and Restart, edit its title plaque, or change the stopwatch fonts and layout. The controller wires the scene's controls and calculates safe-area sizing. The level title and biome are properties on each room root.

In the 2D editor, open the individual room from rooms/. Collision blocks, watches, entrances, exits, gates, spring caps, and air vents are selectable scene nodes. Use **Editable Children** on a scene instance to override artwork locally. The Spore wing is in rooms/prototypes/. The room root exposes casting markers, reward springs, beam links and socket order. DistantSpores and NearSpores are native particle nodes, and CavernPainting has the art, tint, and shader. Gate tracks and lintels are scene-owned. The weight catapult and glow-cap sprites are actual nodes in their packed scenes.

The Conservatory and Long Chain gallery tiles sit under their owning floor blocks in the scene tree. Edit or replace those Sprite2D nodes directly. The Reliquary's lit sconces are under Architecture/Lanterns. Second Hand uses native painted cog, socket marker, doorway, and gate art nodes. Procedural lighting, collision reactions and puzzle state still run in scripts.
