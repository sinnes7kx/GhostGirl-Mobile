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
