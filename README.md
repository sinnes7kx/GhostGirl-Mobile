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
| Godot 4.7 project | `game/` |

## Run it

Open `game/project.godot` in Godot 4.7 (`E:\GODOT\Godot_v4.7.1-stable_win64.exe`) and press F5.

* **Keyboard:** A/D move · Space jump (hold for a higher jump) · J Rose Hook · K throw (hold K to set
  the crate down).
* **Touch / mouse:** drag on the left 40% of the screen to move; the right-hand buttons are hook (rose),
  jump (arrow) and hand.
* **Solution:** hook the crate off the ledge → walk to the pit edge → throw it onto the plate → hook the
  ring and swing across → walk out. A Memory Chest roll follows.

## Tests

```
E:\GODOT\Godot_v4.7.1-stable_win64_console.exe --headless --path game res://tests/run_tests.tscn
```

These check the cosmetic odds, pity, roll codes and save, and that the store honestly reports
"unavailable". They also **play the room with real physics** (hook-pull, throw onto the plate, swing,
exit). `res://tests/screenshot.tscn` (not headless) saves `docs/screenshot_carry.png`.

Re-render the concept boards after editing an SVG: `bash art/concept/render.sh` (uses headless Edge).

## Layout

```
game/autoload/  controls.gd (input map) · cosmetics.gd (wardrobe, rolls, pity, save) · store.gd (IAP interface)
game/player/    player.gd (walk, jump, Rose Hook, carry/throw, arc preview)
game/props/     block · crate · hook_ring · pressure_plate · gate · zone (pit / exit)
game/rooms/     room.gd (background + solved signal) · weighed_door.tscn
game/ui/        hud.gd · touch_controls.gd · reward_panel.gd
game/tests/     run_tests.tscn · screenshot.tscn
```

Player art: right-facing walk and idle strips cut from *Ghost Girl - Walk - Idle (Hook).png* in the
2D-Game repo (halved to 128×110 per frame for mobile).
