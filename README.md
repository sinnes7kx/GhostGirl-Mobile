# Ghost Girl Mobile

A small 2D side-scrolling puzzle game for phones: a pale ghost girl solves rooms with her Rose Hook,
carrying and throwing, and (later) moon spells. Cosmetic collecting is the long tail. It is cosmetic only,
and rolls are always earned, never sold.

| What | Where |
|---|---|
| Design doc (core loop, puzzles, rarity, store, scope) | [docs/GAME_DESIGN.md](docs/GAME_DESIGN.md) |
| ChatGPT prompts (concept art + dev hand-off) | [docs/CHATGPT_PROMPTS.md](docs/CHATGPT_PROMPTS.md) |
| New concept boards (PNG) / editable sources (SVG) | `art/concept/png/`, `art/concept/boards/` |
| Original concept sheets | `art/concept/original/` |
| Godot 4.7 project | `project.godot` (repository root) |
| Controller development plan | [docs/GhostGirl_Mobile_Development_Plan.md](docs/GhostGirl_Mobile_Development_Plan.md) |
| Current long-term design direction | [docs/DEVELOPMENT_DIRECTIVE.md](docs/DEVELOPMENT_DIRECTIVE.md) |

## Run it

Open `project.godot` in Godot 4.7 (`E:\GODOT\Godot_v4.7.1-stable_win64.exe`) and press F5.

* **Keyboard:** A/D move · Space jump (hold for a higher jump) · J Rose Hook · K throw (hold K to set
  the crate down).
* **Touch / mouse:** drag on the left 40% of the screen to move; the right-hand buttons are hook (rose),
  jump (arrow) and hand.
* **Solution:** hook the crate off the ledge → walk to the pit edge → throw it onto the plate → hook the
  ring and swing across → walk out. A Memory Chest roll follows.

## Tests

```
E:\GODOT\Godot_v4.7.1-stable_win64_console.exe --headless --path . res://tests/run_tests.tscn
```

These check the cosmetic odds, pity, roll codes and save, and that the store honestly reports
"unavailable". They also **play the room with real physics** (hook-pull, throw onto the plate, swing,
exit). `res://tests/screenshot.tscn` (not headless) saves `docs/screenshot_carry.png`.

Re-render the concept boards after editing an SVG: `bash art/concept/render.sh` (uses headless Edge).

## Layout

```
autoload/  controls.gd (input map) · cosmetics.gd (wardrobe, rolls, pity, save) · store.gd (IAP interface)
player/    player.gd (walk, jump, Rose Hook, carry/throw, arc preview)
props/     block · crate · hook_ring · pressure_plate · gate · zone (pit / exit)
rooms/     room.gd (background + solved signal) · weighed_door.tscn
ui/        hud.gd · touch_controls.gd · reward_panel.gd
tests/     run_tests.tscn · screenshot.tscn
```

Player art: right-facing walk and idle strips cut from *Ghost Girl - Walk - Idle (Hook).png* in the
2D-Game repo (halved to 128×110 per frame for mobile).

## Project root migration (2026-12-08)

The Godot project now lives at the Git root. Open `project.godot`, not the old recent-project entry pointing to `game/project.godot`. All tracked Godot resources moved together, so `res://` paths and the application name (and therefore the ordinary `user://` save location) remain unchanged. Concept boards, docs, server and tools are excluded from Godot's import scan. Historical notes may still refer to the former `game/` layout.

Back up your working copy and local art before switching branches or pulling. Older downloaded packs have a `game/art/` or `game/audio/` prefix: **do not extract those directly into the new project root and expect them to be imported**. If the files are already installed in the old local `game/` directory, run `python tools/migrate_local_assets.py` from the new root. This copies only art/audio files, never deletes sources or overwrites conflicting files. For an older archive extracted to a temporary directory, run `python tools/migrate_local_assets.py --source /path/to/extracted/game`. Review any reported conflicts yourself. For the original menu pack, `python tools/install_menu_art.py /path/to/GhostGirl_Living_Menu_Assets.zip` still checks all 36 original texture hashes and now installs into `art/menu/`. Keep earlier local PNG packs and approved main menu artwork. Do not copy the old .godot cache; Godot reimports assets.

CI uses Godot 4.5.1; the project declares 4.7. This path migration does not change either version or claim Android or visual approval. Follow the uploaded controller plan in order, then the new design directive; no automatic merge.

## Raster cosmetics (v2)

Install the combined 31-PNG pack `GhostGirl_Raster_Cosmetics_v2.zip` from the repository root with `python tools/install_raster_cosmetics.py /path/to/GhostGirl_Raster_Cosmetics_v2.zip`. It includes all thirteen formerly SVG-backed world textures and matching cards, four additional existing icons and the earlier throwing cog. No new vector art. Install before trying those cosmetics. Verify the archive and files using `--check`; strict Godot validation: `GHOST_GIRL_REQUIRE_PAINTED_ART=1 godot --headless --path . --fixed-fps 60 res://tests/seamstress_test.tscn` after import. Old local SVGs are ignored. A plain CI checkout checks missing-art behavior, not installed painted appearance. New real dress skins still require separate authored animation atlases.

## Required committed artwork (restoration)
The former artwork packs were never part of the tracked Git tree. Moving the Godot project root changed their local path, which made that dependency particularly visible. The recovered asset set consists of 38 original WebP menu textures (including the saturated default and alternate main painting), four original audio files and 31 cosmetic/cog PNGs. The supplied `GhostGirl_Artwork_Restore.zip` uses the current root layout; the equivalent binary Git patch can be applied to a clean checkout of this PR branch with `git apply --index GhostGirl_Artwork_Restore.patch`. For an existing working tree with installed local art, back up those files and extract the root-layout ZIP instead. Stage the recovered artwork and commit it on the PR branch. Do not commit the ZIP itself or a .godot cache. Verify using `python tests/check_required_artwork.py` after staging, then commit and push. CI deliberately fails until all 73 required assets are tracked and match the recovered bytes. A new approved art revision must update the checksum as a reviewed change. Do not use the former local-pack installation instructions as a release workflow. The new graphical test checks actual menu art, not stand-ins. The repository code changes alone do not upload the artwork; the binary patch/ZIP is the one-time transfer still required.


## Edit in Godot
See [the editor guide](docs/EDITOR_WORKFLOW.md). The landscape menu uses scene-owned nodes, and the player sprite uses a shared native SpriteFrames resource. The 73 approved raster/audio assets are now tracked in Git. Earlier installation steps are historical recovery instructions, not needed in a complete checkout.
