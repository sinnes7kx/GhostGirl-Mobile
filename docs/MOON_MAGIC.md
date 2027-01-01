# Moonlight magic — first physical spell
The existing casting animation launches a real 360-unit swept projectile at 800 units/second. Solid layer-1 architecture blocks it. New moon runes activate only when the projectile reaches them; prior rooms keep their established local cast-release signal to avoid changing legacy puzzle mechanics and timing. Misses and hits have different short visual impacts. No mana cost, expiry, damage, or input deadline.

Moonwoven Passage (room 10) introduces three linked permanent runes: the first and second reveal actual solid bridges over gaps, and the final unlocks the gate. Falls do not reset activated runes. The new room has provisional original procedural decoration, not final painted art. Regression covers out-of-range and wrong-facing casts, wall occlusion, persistent bridge collision, and input-driven traversal. Further uses could include charging lanterns, dispelling barriers, revealing invisible inscriptions and redirecting moving mechanisms. Existing character artwork and saves are unchanged.

The spell also breaks crystal and frees what is frozen in it: see `MOON_CRYSTAL.md`.

Cutting, pushing, freezing, growing and lighting: see `MOON_MAGIC_PIECES.md`.
