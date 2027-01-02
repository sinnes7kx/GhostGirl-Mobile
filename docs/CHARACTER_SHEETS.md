# Ghost Girl's sprite sheets

`art/player/girl/` holds twelve sheets of 8 × 8 cells (200 × 256 pixels each). Every sheet exists once per layer:

| File | What it is |
|---|---|
| `*_body.png` | Her skin and face. Ends shortly under the dress; there is no undressed layer. |
| `*_dress.png` | The dress. Tinted by the equipped dress colour. |
| `*_hair.png` | Her hair. |
| `*_front.png` | Mask of what lies in front of her hook hand. The hook is hidden there, so it sits in her fist. |

All cells face right and share one origin: her feet at (76, 250). Left is the mirror image. `player/animation_atlases.gd`
draws the layers with one small shader and is the only place that knows about sheets.

| Sheet | Clips (cells) |
|---|---|
| idle | hook_idle 64 |
| nails | idle_nails 64: now and then she checks her nails |
| walk | hook_walk 32 (run), stroll 32 |
| air | hook_jump 64 |
| fall | fall 54 |
| calm | land_tidy 40 (straightens herself after a jump), object_rest 24 |
| swing | hook_swing 64 |
| hook | hook_use 64 |
| aerial | hook_air 36, hook_release 28 |
| magic | spell_cast 64 |
| throw | object_throw 64 |
| carry | object_carry 32, object_pickup 32 |

Everything she does with her body in motion changes picture up to 60 times a second; cells are spent where she moves fastest.

## The painted light

The same shader lights her while the game runs; the sheets stay as rendered. Hair gets gloss that runs round her head,
cloth a satin sheen and deeper folds, skin a hint of warmth, all shadows go violet and the moon draws a thin rim on her
left side whichever way she faces. It reads slopes from the brightness of each layer, so new outfits need nothing extra.
`shading` in `player/ghost_girl_layers.gdshader` sets how strong it is: 0 is the plain sheet, 1 the full look.

## Attachment points

`player/ghost_girl_sheets.gd` lists for every cell where her hands, hook grip, head and back are, with their lean. Use
`Atlases.point(sprite, "head")`. Halos, wings, carried objects and the held hook follow these. The hook is never
painted in: `player/held_hook.gd` puts the equipped one into her hand.

## Skins

A skin is another figure with sheets of its own in `art/player/girl/<skin>/`, the same cells, and its own points and clip
lengths in a script like `player/ghost_girl_two_legs_sheets.gd`, listed in `SKINS` of `player/animation_atlases.gd` and of
`autoload/cosmetics.gd`. The choice is saved in the Wardrobe's save as `skin`; older saves have none and show the first girl.
Everyone has every skin from the start. Dresses, hairstyles and shoes are painted for each figure apart: what was made for a
skin lies in its folder (`<skin>/<outfit>/`, `<skin>/hair/<hair>/`, `<skin>/shoes/<shoes>/`), and `Cosmetics.fits` asks whether
it is there. What does not fit waits, and she wears her own instead. Hooks, spells, headpieces, wings, pets and trails go with every skin: ask for points
through `Atlases.point`, `values` or `points`, never through `CLIPS`, and the right figure is used. Physics never uses them.
Made for Ghost Diva alone (`two_legs/`, 2027-01-02): the dress `black_lace`, and the shoes `violet_stripes` and `prism_stripes` (stockings,
no heel) and `rose_lace_boots`. The shoes come from Ghost Girl Studio. A dress brings only its `*_dress.png`, a hairstyle its `*_hair.png`, shoes
their `*_body.png`, of which the game shows the legs. Shoes that exist for one figure only are offered and can be found like any other piece;
`preview_only` stays on the four older pairs until they cover every sheet.
In the Wardrobe's 3D view `player/ghost_girl_springs.gd` moves the two-legged girl's hair and skirt; in her sheets the hair is
painted that way.

## Dresses

A dress in the catalog with only `tints` recolours the white dress. One with `outfit` has a shape of its own and brings
its `*_dress.png` sheets in `art/player/girl/<outfit>/`, with the same cells and points; `*_body`, `*_hair` and `*_front` only
where they differ from her own. Only the worn set is loaded.
A hairstyle (`slot: hairstyle`, `hair`) adds one more layer, `art/player/girl/hair/<hair>/*_tie.png`, over any dress.

## Making them

`tools/character/bridal_dress.py` makes the lace gown (`bridal/`) and its bloodied twin (`bloody/`) from the finished sheets of the black gown; no 3D model needed.

See `tools/character/full_model/README.md`, and `tools/character/two_legs_model/README.md` for the two-legged skin. After new sheets, import the project and run
`godot --headless --path . -s res://tools/build_girl_frames.gd`.

## Headgear, wings and the scythes

Nothing on her head is a flat picture in the Wardrobe's 3D view. Tiaras, crowns, horns, combs, the bow and the crescent halo
are models in `art/parlour/models/` (made by `tools/character/studio/head_models.py`). The painted rings and the veil are
bent round her head by `effects/head_wrap.gd`, which also gives the levels their two halves: one behind her, one in front.
How high a ring floats, how wide it is and which way its ornament looks is in `RINGS`; the veil is in `VEILS`. Each girl's
head has its own size in `HEADS` (`effects/cosmetic_accessories.gd`).

Wings are drawn by `tools/character/studio/wings.py`. Its clockwork pair and the two crowns of `head_models.py` also need
`crowns.py`, which comes with the custom cosmetics work.

The Eternal scythes turn in her fist: 48 views in `art/parlour/world/`, and a model for the Wardrobe that stays out of git.
`flame` in the catalogue is the colour its glowing parts give off. `tests/new_looks_test.tscn` checks all of this.
