# Cosmetics studio

New dresses, hair colours, shoes and headpieces from small recipe files: sprite sheets for every move, plus snapshots, without Blender.

## The window

Double-click `Ghost Girl Studio.pyw`. Pick a type, a name, colours and a pattern, then **Preview** or **Make the sheets**. On the
first start it offers to install its helper packages. **Load model kit** takes the `kit.zip` described below; shoes work without it.
**Several at once** makes a whole batch of saved recipes. It needs a normal Python from python.org, which brings tkinter along.

## The command line

    pip install -r tools/character/studio/requirements.txt
    python tools/character/studio/cosmetics.py check my_dress.json
    python tools/character/studio/cosmetics.py make my_dress.json --preview     # snapshots only
    python tools/character/studio/cosmetics.py make *.json                      # all sheets and snapshots
    python tools/character/studio/cosmetics.py make *.json --install            # and into art/player/girl

Results go to `$GG_WORK/studio/out/ID/` (`GG_WORK` is `~/ghostgirl_studio` unless set):

- `poses.png`: six moves with the painted light of the game
- `turn.png`: the four fixed angles (game, front, side, back)
- `run.gif`: her run (not with `--preview`)
- the sheets themselves; `gallery.png` one folder up shows a whole batch together

Look at the snapshots before `--install`. Afterwards open the project in Godot once, so it imports the pictures, and paste the
printed line into `CATALOG` in `autoload/cosmetics.gd`.

## Her files

Dresses and hair need her working files, which stay out of this public repository. On a machine that has them:
`cosmetics.py kit save kit.zip`, and on the new one `cosmetics.py kit load kit.zip`. Shoes and headpieces need nothing; the mesh of the shoes is built once.

## Recipes

One JSON object, or a list of them. Colours are six hex digits. Only `id` and `kind` are required. See `examples/`.

| kind | fields |
|---|---|
| `dress` | `from`: white, patchwork, gothic. `colors`: bodice, sleeves, belt, skirt, skirt_low (the skirt fades into it), trim. `pattern`: `type` (stars, dots, stripes, checks, hearts), `color`, `on` (skirt, bodice, sleeves), `count` 4-24 around the skirt. `lace`: colour of a lace hem. `puff`: 0-1, rounder sleeves. |
| `hair` | `style`: long, bun, braid, curls, bob. `color`. |
| `shoes` | `style`: ivory, rose, patch, glass. `colors`: upper, edge, sole, sock, stripe, bow, rose, metal. `material`: satin, patent, glass. `pearl`: true or false. |
| `headpiece` | `style`: imp, tall, ram (horns), tiara, halo, bow, comb. `colors`: horns have foot, tip, metal, gem; tiara metal, gem, stone; halo moon, star, metal, gem; bow ribbon, metal, gem; comb rose, rose_dark, leaf, metal, gem. `size`: 0.7-1.3 (halo to 1.2). `light`: none, soft, sparkle, moonlit; it only shows in the game. |

A headpiece is one picture for the game and one card for the wardrobe. `make` prints two lines for it: one for `CATALOG` in
`autoload/cosmetics.gd` and one for `MODELLED` in `effects/cosmetic_accessories.gd`.

`id` names the folder (small letters, digits, _) and `name` is what the player reads. New shapes, such as another cut of dress,
still are a function in `full_model/outfits.py`; `cosmetics.py game-dress NAME` then draws that dress just as fast.

## For another program (Lily)

`cosmetics.py watch FOLDER` makes every recipe put into `FOLDER/inbox`. For `inbox/x.json` it writes `results/x.json`
(`ok`, `errors`, and per look the `snapshots` and `sheets`) and moves the recipe to `done` or `failed`. Write the file under
another name first and rename it to `.json` when it is complete. With `--preview` it makes only the snapshots.
It never touches the game unless it is started with `--install`.

### Practice

`lessons.py` lets a program learn recipes with checks that no model can talk its way past. It draws nothing and needs no model files.

- `lessons.py guide` prints how recipes work, short enough for a prompt.
- `lessons.py list` prints seven lessons as JSON, easiest first: `id`, `title`, `project`, `task`.
- `lessons.py grade ID answer.json` prints JSON: `ok`, `checks` (each with `name`, `ok`, `say`), `errors`, `path`, `project`, `skill`, `limit`.
  It exits with 0 when passed, 1 when not, 2 for a wrong command.

A journal should record what `grade` says, failures too. A pass shows a correct recipe, not a pretty one: a person judges the snapshots.

## How it stays true to the old sheets

`trace.py` has the lights, camera, materials and pixel filter of `full_model/scene.py`, and `sheets.py` still cuts the layers. All
layers of a picture come from one pass. Poses are solved once and kept; they are pinned to the times in
`player/ghost_girl_sheets.gd`, and the tool stops if her head is not where that file says.

One thing is different on purpose: her long hair no longer leaves its shadow on body and dress, so short hairstyles look right.
`--hair-shadow` brings it back.
