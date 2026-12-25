# Ghost Girl from the full puppeteer model

Uses the model's own mesh, recoloured: no puppets, closed neckline, longer dress, lowered arms.
The models are the owner's files and are not in the repository. Intermediate files go to `GG_WORK`.

1. `python3 ../puppeteer.py MODEL.glb $GG_WORK` writes `whole.npz`. It also needs `tex.npy`, the
   model's base colour as a bottom-up 2048x2048x3 uint8 array.
2. Save the first model's hair as `$GG_WORK/oldhair.npz` (`v`, `f` from `rig.Rig(seg).head['hair']`).
3. `arm.py R 0`, `feet.py`, `ivory.py`, `hair.py`.
4. `build.py PALETTE OUTFIT-FEET-HAIR VIEWS SAMPLES [mesh.npz]`, e.g. `build.py patch ivory-bare-long 0,-40,face 12`
   - palette `patch` or `moon`; outfit `ivory` or `patch`; feet `bare` or `boots`;
     hair `long`, `pigtails`, `half` or `bob`; views are yaw degrees or `face`. Images go to `$GG_WORK/r/`.
   - At most three at once: each needs several GB of memory.

`two_legs.py` (needs `GG_GLB`) removes the first model's extra leg and writes `ghost_girl_two_legs.glb`.
