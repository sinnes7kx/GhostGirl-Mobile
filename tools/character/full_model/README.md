# Ghost Girl from the full puppeteer model

Uses the model's own mesh, recoloured: no puppets, closed neckline, longer dress, lowered arms.
The models are the owner's files and are not in the repository. Intermediate files go to `GG_WORK`.

1. `python3 ../puppeteer.py MODEL.glb $GG_WORK` writes `whole.npz`. It also needs `tex.npy`, the
   model's base colour as a bottom-up 2048x2048x3 uint8 array.
2. `own_head.py` (needs `GG_GLB`, `GG_SEG`) takes Ghost Girl's own face, hair and arms from the first model.
3. `feet.py`, `ivory.py`.
4. `build.py PALETTE OUTFIT-FEET-HAIR VIEWS SAMPLES [mesh.npz]`, e.g. `build.py patch ivory-bare-long 0,-40,face 12`
   - palette `patch` or `moon`; outfit `ivory` or `patch`; feet `bare` or `boots`;
     hair `long`, `pigtails`, `half` or `bob`; views are yaw degrees or `face`. Images go to `$GG_WORK/r/`.
   - At most three at once: each needs several GB of memory.

`foot_sheets.py render SHEET PART/OF`, then `foot_sheets.py pack SHEET`, makes her feet alone as templates for shoes, one sheet per foot, in the same cells
as her other sheets: `art/player/girl/feet/` in game size, `../templates/feet/` twice as large with `feet.json` (ankle and toe of every frame).
Draw a shoe over both feet, keep the sheet size, and lay it over her body.

`two_legs.py` (needs `GG_GLB`) removes the first model's extra leg and writes `ghost_girl_two_legs.glb`.

## Shoes and stockings

`feet.py`, then `heels.py make`. `heels.py show STYLE OUT.png` renders a pair alone (`ivory`, `rose`, `patch`, `glass`).
`heels.py wear GIRL.glb STYLE OUT.glb` puts them on her finished figure (a GLB with the parts Body, Dress, Hair and
Head), with stockings up under the hem and all of her raised onto the heel; `heels.py look OUT.glb OUT.png` renders it.
Keep her GLBs out of this public repository.

`heels_on.py render STYLE SHEET`, then `heels_on.py pack STYLE SHEET...`, puts them into her animations without any model
of her: body sheets with stockings and shoes in `art/player/girl/shoes/STYLE/`, one style per dress. A sheet can only be
packed when `art/player/girl/feet` and her body sheet show the same frames. So far: walk, idle, calm, nails. The game does
not use them yet; when it does, she must be drawn 5 sheet pixels (about 2 game pixels) higher, because of the heel.

## Animation

1. `build.py patch ivory-bare-long none 1 $GG_WORK/girl.npz` exports the finished parts.
2. `lite.py` makes lighter copies (`lite.npz`).
3. `animate.py run|walk|idle|dash OUT_DIR [WIDTH HEIGHT SAMPLES YAW PART/OF FRAMES]` renders a clip.

`motion.py` holds the skeleton and the performances. Feet follow the ground
exactly while planted. `animate.py` bends the mesh and simulates hair and skirt;
the skirt always wraps around both legs. Loops: run 32 frames in 8/15 s, walk 52 frames in 13/15 s, idle 64
frames in 8/3 s. `dash` is idle, push-off, run, skid and settle in one take.

`acting.py` holds her performances as keyed poses: idle, nails (idle now and
then), jump, hook, spell, swing, release, pickup, carry, carry_idle, throw. The
near hand rests on her hip; the far hand holds the hook and casts, because the
camera sees it. Every clip also writes `points.json` with hands, head, neck and back (for wings) per
frame for attachments. `GG_PROPS=1` adds a preview crate.

Nothing she holds is painted into her. Clips with `prop='hook'` or `'rope'` also
write `front/NNN.png`: only what lies between the camera and her palm. Draw her,
then any hook at `grip` (position, angle, how closed the hand is; index 1 is the
hand with the hook), then `front`, and the hook sits inside her fist. The spell is cast with both
hands and has no effect of its own: light belongs in Godot, from the middle of
`hands`, released at 0.50 s. After a jump she tidies herself up from 1.2 s on;
that tail is only for when the player leaves her standing.

`airhook` throws the hook while she is off the ground (released at 0.24 s) and
ends in the first pose of `swing`, so the two play straight on. All clips face
right; facing left is the mirror image, with the hook mirrored along.

Hanging clips set `hang=1`: her body is placed under `CHAIN` and both fists are
solved onto it, with arms a quarter longer than life so they clear her head.
`swing` is one pass, back to front, as if the chain hung straight down. In the
game turn the picture with the chain, pick the frame from her place on the arc
and mirror her for the way back. `fall` loops for as long as a drop lasts;
`jump` gives the take-off (to 0.62 s) and the landing (from 0.86 s).
Lids, lid edge, lashes and blush are made by `Lids` in `animate.py`.
At both ends of the swing she turns past the camera (`turn`, 0 side view to 1
facing us), so its last frame, mirrored, runs into its first. After a hook
throw, start the first pass at 0.24 s, where `airhook` ends.

## Sprite sheets

- `sheets.py render SHEET PART/OF` renders one sheet's cells into `$GG_WORK/cells`; run four parts side by side.
  `sheets.py pack` writes the sheets and `player/ghost_girl_sheets.gd` (timing and attachment points).
- `outfits.py patchwork`, then `outfits.py gothic` and `outfits.py pigtails` make other dresses and hair from the full model
  on the same body and the same moving skirt. `GG_OUTFIT=patchwork sheets.py ...` renders and packs a full set for a dress,
  `GG_HAIR=pigtails sheets.py ...` the extra hair layer. A new dress is one function in `outfits.py`.
- `export_glb.py` writes the finished character as a GLB file.

## Rigged model

`rig.py bake CLIP...` (split the clips over a few processes), then `rig.py build OUT.glb`. Twelve performances on one skeleton with
Godot's humanoid bone names, hair and skirt as bone chains carrying the simulated cloth, a `Blink` shape key, and
`LeftGripPoint`, `RightGripPoint`, `HaloPoint` and `WingsPoint` to attach things to. Clips ending in `-loop` loop by themselves in Godot.
Fitted weights are kept in `$GG_WORK/rig/weights.npz`; delete it after changing the mesh or the bones. Do not commit the GLB.

## Hairstyles

`hairdo.py make GIRL.glb STYLE OUT.glb` gives her finished figure another hairstyle (`bun`, `braid`, `curls`, `bob`) and
`hairdo.py look OUT.glb OUT.png [YAW]` renders it.

`hair_on.py prep GIRL.glb RIGGED.glb` once, then `hair_on.py render STYLE SHEET` and `hair_on.py pack STYLE SHEET...` put a
hairstyle into all her animations: `art/player/girl/hair/STYLE/SHEET_hair.png`, which the game draws instead of her long hair.
It solves every pose again at the times in `player/ghost_girl_sheets.gd` and stops if her head would not match, so run it
again when her sheets change. Set `GG_THREADS=1` and run one sheet per core; a sheet takes one to two minutes.

## Headpieces

`head_pieces.py game [ID...]` renders the tiara, halo, horns, rose comb and bow into `art/parlour/world` and
`art/parlour/icons`; `head_pieces.py wear GIRL.glb ID OUT.png [YAW]` shows one on her. In the game
`effects/cosmetic_accessories.gd` places them on the `head` point of her sheets (`MODELLED`) and
`effects/headpiece_light.gdshader` adds the gleam, the sparks and the light of the halo.
