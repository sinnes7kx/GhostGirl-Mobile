# The two-legged skin's sheets, from `ghost_girl_two_legs.glb`

Draws the sheets in `art/player/girl/two_legs/` from her rigged two-legged model, with the hair moved by the same springs as
`player/ghost_girl_springs.gd`. The cells, clips and layers are those of `../full_model`, whose performances are used.

The models are the owner's files. Set `GG_MODELS` to their folder and run everything from a work folder outside the
repository. Needs numpy, scipy, Pillow and embreex; `comp.npy` and `vcol.npy` (parts and colours of the mesh) must be there.

1. `lab.py`, `t1.py`: split the mesh into hair, head, dress and arms, give it bones and weights (`m.pkl`).
2. `cells.py CLIP...`: bones and attachment points of every cell, into `cells/`. Clip names as in `ghost_girl_sheets.gd`.
3. `draw.py SHEET`: one sheet with its layers, into `out/`. One core each.
4. `pack.py`: copies the sheets and writes `player/ghost_girl_two_legs_sheets.gd`. Then import.

`final.py OUT.glb` writes the rigged model; `wglb.py OUT.glb` the same with the dress as its own mesh, for the Wardrobe
(`art/player/model/ghost_girl_two_legs.glb`, not in the repository).

In her sheets the dress is closed at the neck and has a lining under the skirt, and in the air her thighs stay low
enough for the skirt to cover them.
