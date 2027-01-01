# Moon crystal: something her spell can break
Amethyst growing from a floor or hanging from a ceiling, with a weight frozen inside. Her spell shatters it and the weight is then an ordinary crate: it falls, can be hooked, carried and thrown, and presses plates.

**Pieces** (Ghost Girl dock, Objects): *Moon crystal (weight inside)* is `kit/moon_crystal.tscn`; *Crystal wall (spell breaks it)* is `kit/crystal_wall.tscn`, the same piece with nothing inside.

| Inspector | |
|---|---|
| Size | Width and height. Wider, Taller and so on work on it. |
| Hanging | Grows down from a ceiling instead of up from a floor. The position is always the middle of its root. |
| Contents | The scene frozen inside. Empty makes a plain barrier. |
| Recallable | A spell on the broken root calls the contents back. |

**Rules**
- Unbroken it stops her, crates and the hook, like bars. Moonlight passes into it, so it can be struck anywhere on its height.
- What is inside has no body and no groups until it is free: it cannot be picked up, hooked, or press anything through the crystal.
- The seams between the shards glow and breathe before it breaks, and what it holds is visible inside.
- Broken it stays broken for the attempt, also when she falls. Restarting the room freezes it again.
- **Nothing gets lost.** In a pit, or dropped in a fall, the weight returns to where it was frozen. Left anywhere else, the root glows, and a spell on it calls the weight back. A root is no target while its weight lies beneath it or is in her hands.
- It is a source for **Connect**: a broken crystal reads as switched on. It also emits `broken` and `recalled`.
- An aimed-for root can draw the spell away from another target behind it. Leave some distance, or turn Recallable off where the weight cannot get out of reach.

**Art and sound.** `kit/crystal_paint.gd` cuts the crystal from the existing painting `art/reflections/optics/prism.png` into shards. The light in the seams is the same painting, brightened. `audio/crystal_shatter.wav` comes from `tools/audio/make_crystal.py`.

## Prototype: The Amethyst Well
`rooms/prototypes/amethyst_well.tscn`; open it and press F6. It is not part of the campaign.

Two weight-only plates share the lower floor: one wakes the elevator, one, at the foot of a well, opens the exit gate upstairs. Only one weight can be seen from the start. It has to stay on the elevator's plate, so the second must come from upstairs, out of the crystal that bars the gallery, and go down the well. The crystal wall at the foot of the well shows the second plate from the start and is the way out for anyone who falls in.

`tests/moon_crystal_test.tscn` plays the room with real input and checks retry, recall, pits, falling with the weight, and wiring. In a window, `-- --shots=<folder>` also saves pictures.
