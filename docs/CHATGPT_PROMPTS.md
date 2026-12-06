# Prompts for ChatGPT (images and development)

Copy-paste ready. Images work best in ChatGPT with image generation. **Always attach 1–2 of the original
concept sheets** (`art/concept/original/*.webp`) as a style reference, and the matching board from
`art/concept/png/` as a layout reference when one exists.

---

## A. Style anchor (paste this first in every new image chat)

```
You are the concept artist for "Ghost Girl", a 2D side-scrolling mobile puzzle game.
Match the attached concept sheets exactly in character design and rendering.

CHARACTER: a small pale ghost girl, about 3.5–4 heads tall, childlike proportions, very long wavy
silver-lavender hair, large hollow solid-black eyes with no pupils, small mouth, bare feet, a knee-length
white lace dress with frayed, translucent hem. She carries the "Rose Hook": a deep-red rose with a curved
silver crescent blade and filigree, on a glowing pale-violet spectral chain.

ART STYLE: painted gothic storybook illustration with soft, visible ink linework and slightly grimy,
hand-textured surfaces. Victorian gothic architecture (spires, iron fences, cathedral arches, gas lamps,
fog, moonlit skylines). Surreal fairytale set pieces (giant clockwork, floating furniture, oversized
pocket watches). Palette: 80% desaturated violet, slate and bone white, 15% warm lamp ochre, 5% deep
rose red reserved for important objects. Moonlight is the only cool light source. Checkerboard floors,
red roses, tarnished brass, cracked plaster, lace.

MOOD: melancholic, eerie-beautiful, gentle and sad. NOT horror: no blood, no gore, no monsters, no
jump-scare faces. Elegant, readable, lovable.

FORMAT RULES: clean silhouettes for anything the player interacts with; ornament stays in the
background. Concept-sheet layout with ornate thin gold frame lines, small serif labels.
```

---

## B. Concept sheets (one per message, after the anchor)

**B1. Puzzle storyboard: The Weighed Door** *(attach `png/01_puzzle_weighed_door.png`)*
```
A 4-panel gameplay storyboard sheet titled "THE WEIGHED DOOR", side view, 16:10.
Room: a moonlit gothic hall with a checkerboard floor, a pit with iron spikes in the middle, a high stone
ledge with an ornate crate (clover-cross carving), a brass hook ring hanging on a chain above the pit, and
on the far side a brass pressure plate next to a portcullis gate.
Panel 1: she throws the Rose Hook at the crate on the ledge; the chain glows violet; the crate is pulled
down toward her. Panel 2: she carries the crate overhead at the pit edge; a dotted white arc shows where it
will land on the plate. Panel 3: the crate lands on the plate with a soft burst of light and rose petals;
the gate rises with a "tick". Panel 4: she swings across the pit on the hook ring, hair and dress
streaming, and lands by the open gate. Number each panel with a small label in a gold frame.
```

**B2. Ability combinations** *(attach `png/02_ability_combos.png`)*
```
A 6-card concept sheet titled "HOW HER ABILITIES COMBINE", each card a small side-view vignette:
1 Hook + Throw: pulling a crate off a ledge, then throwing it over a gap onto a plate.
2 Carry + Swing: she throws a glowing lantern across a gap first, then swings after it on a ring.
3 Spell + Hook: she casts a moon-orb that reveals a hidden, ghostly hook ring for a few seconds.
4 Push + Hook: she pushes a heavy carved block under a ring to swing clear of a spike row.
5 Throw + Clockwork: she throws a brass gear into a giant wall clock; the minute hand becomes a moving platform.
6 Carry + Darkness: she carries a lantern in a dark gallery; a large but gentle shadow moth shies away from the light.
Short serif caption under each card.
```

**B3. Wing map: The Clockwork Nave** *(attach `png/03_wing_map_clockwork_nave.png`)*
```
A cutaway illustration of a gothic cathedral built around a giant stopped clock, in a dollhouse-style
cross-section showing six small puzzle rooms connected by stairs and ladders, with a reward room with a
treasure chest under the clock. Moonlit skyline of spires behind it, fog at the bottom. Each room has a
tiny readable vignette of its puzzle (ring swing, lantern, checkerboard tiles, clock hand, glass
conservatory, chain of hook rings). The tiny ghost girl appears in the first room. Map legend in a gold
frame. Side view, 16:10.
```

**B4. Wardrobe and rarity tiers** *(attach `png/04_wardrobe_rarity.png`)*
```
A cosmetic collection sheet titled "THE WARDROBE OF MEMORIES". Five collectible item cards in a row, each
with a different frame SHAPE and colour so tiers are readable without colour:
FADED: plain grey rectangle, an ash-grey mourning dress, muted.
LACE: bone-white card with scalloped lace edges, a lace collar ribbon.
ROSE: deep red card with rose-vine corners and falling petals, a "Bleeding-Heart" Rose Hook skin.
MOONLIT: arched cathedral-window card with a silver-violet halo, a moon-orb spell glow.
ETERNAL: antique gold octagonal card with clock-hand ornaments and a stained-glass glint, a tiny
clockwork-bird companion holding a pocket watch.
Below: a 5-step treasure-chest reveal strip (odds card, lid lifts with tier light, card appears, traits
listed, ghost girl wearing the item). Elegant, calm, not flashy casino style.
```

**B5. Mobile UI and touch controls** *(attach `png/05_mobile_ui_touch.png`)*
```
A mockup of a landscape smartphone showing gameplay: the ghost girl on a checkerboard floor in a moonlit
hall, a glowing hook ring target. Overlaid minimal gothic UI: a translucent floating move pad bottom-left,
an arc of round buttons bottom-right (a large deep-red rose button for the hook, a jump arrow, an open
hand, a crescent-moon spell button), a thin top bar with a pause icon, the room name in a serif font and a
pocket-watch counter "1/3". Buttons look like engraved silver and glass, translucent. Number labels
and a short legend below the phone.
```

**B6. The Seamstress's Parlour (cosmetic store hub)**
```
Side-view interior of a small candle-lit attic: slanted wooden beams, moonlight through a round
window, a tall ornate mirror on the left, an old wardrobe, an iron-bound memory chest glowing faintly, and
on the right a faceless dress-form mannequin "seamstress" with pins and measuring tape, standing beside a
rotating clothes rack holding three dresses, a ribbon and a rose-hook skin, each on a small brass price
tag. The ghost girl stands in the middle looking at herself in the mirror. Cosy, quiet, melancholic.
Also show a separate UI panel for the store: item cards with a fixed real-money price, "Owned" stamps, a
"Try on" button, a "Restore purchases" link. No timers, no sale banners.
```

**B7. Wing environment keyframes (one prompt per wing)**
```
Wide 2D side-scroller background, 3 parallax layers clearly separated (far skyline, mid architecture,
near foreground silhouettes), plus an empty walkable floor band at the bottom third for gameplay.
Wing: <pick one>
- "Clockwork Nave": cathedral interior full of giant watch gears, pendulums and a stopped clock face.
- "Lace Conservatory": glasshouse of glass roses, floating teacups, lace curtains, pale green moonlight.
- "Drowned Library": half-flooded library, floating books, ink-black still water, reflections.
- "Moon Cathedral": inverted spires hanging from the sky, a huge moon, silver dust.
```

**B8. Cosmetic item sheet**
```
A sheet of 12 cosmetic items for the ghost girl on a dark background, laid out in a 4x3 grid with
labels: 3 dresses (mourning, moth-wing, stained-glass), 3 headpieces (black lace veil, rose crown,
pocket-watch hairpin), 3 Rose Hook skins (bleeding heart, frost lily, brass clockwork), 3 companions
(a tiny moth, a clockwork bird, a floating candle). Each shown on a small turnaround of the girl or as a
clean item icon. Readable at phone-icon size.
```

**B9. Sprite poses for animation (side view)**
```
A side-view animation reference sheet of the ghost girl facing right, plain dark background, evenly
spaced, same scale: idle (4 frames), walk (8), jump up / fall / land, hook throw (6), swinging on chain
(3), pull object (4), carry crate overhead idle and walk (4+8), throw (5), push heavy block (6),
fade-out and reform (6). Consistent proportions, clean silhouettes, no motion blur.
```

**B10. 2.5D diorama keyframe** *(attach `png/06_formats_compared.png`, panel B)*
```
A 2.5D side-view game screenshot concept: a real 3D gothic hall built like a theatre-stage diorama,
seen from the side with slight perspective. Back wall with arched windows and moonlight shafts, a
checkerboard floor receding in depth, a dark pit in the middle, a brass hook ring hanging above. The
ghost girl (rendered as a soft stylised 3D figure that still looks hand-painted) stands at the pit edge
casting a soft shadow. Warm candlelight on the right, fog in the pit. Tilt-shift miniature feel.
```

**B11. Isometric "Doll's House" room** *(attach `png/07_isometric_dollhouse_wing.png`)*
```
An isometric diorama of a single floating dollhouse room in the night sky: two cut-away walls with faded
rose wallpaper and a round moon window, a checkerboard floor, a giant porcelain teacup used as
furniture, a bookshelf on the wall, a small carved crate, a brass pressure plate, a hook ring on the
wall. The tiny ghost girl stands in the middle under lamplight. The room's base is a dark wooden plinth
with gold trim, and a faint curved arrow shows that the whole room can rotate. Jewel-box,
handcrafted miniature look.
```

**B12. Portrait tower climb (daily mode)**
```
A portrait (vertical) smartphone gameplay concept: the inside of a tall gothic clock tower seen side-on,
stacked ledges and hook rings going upward, the ghost girl mid-swing on her rose chain, gears turning in
the walls, moonlight from a high window. Minimal one-thumb UI at the bottom (a rose button and a
small hint "tap a ring to hook"). Height marker on the side like a clock dial.
```

**B13. Wardrobe screen in the mirror**
```
A mobile UI screen: the ghost girl standing inside an ornate oval mirror frame, a carousel of slot
tabs around it (dress, headpiece, rose hook, spell glow, trail, companion), owned item cards below with
tier frames (grey plain, lace scalloped, rose vine, moonlit arch, eternal gold octagon), a Thread
counter and a visible pity meter. Dark velvet background, gold filigree, readable at phone size.
```

---

## C. Development hand-off prompt (when you continue coding with ChatGPT)

```
I'm building a small 2D side-scrolling mobile puzzle game in Godot 4.7 (GDScript), landscape 1280x720,
GL Compatibility renderer. I'll paste files when asked. Rules:
- Keep it small: one script per system, rooms are scenes, no version numbers in file names.
- No combat. Abilities: walk/jump, Rose Hook (tap = auto-target; latches rings to swing, pulls light
  objects to the player), carry/throw (arc preview), push heavy blocks; spells later.
- Cosmetics are visual only. Rolls are earned in play, odds shown, pity timers, duplicates -> Thread.
  Money buys specific items only (never rolls), via a Store autoload that reports "unavailable" when
  billing isn't configured; never show fake buy buttons.
- Touch controls: floating left move pad; right buttons Jump, Hook, Hand.
Project layout:
  game/project.godot, game/autoload/{cosmetics.gd,store.gd},
  game/player/{player.gd,player.tscn}, game/props/{crate,hook_ring,pressure_plate,gate,block}.*,
  game/rooms/weighed_door.tscn, game/ui/{touch_controls.gd,hud.gd,reward_panel.gd}, game/tests/run_tests.gd
Read docs/GAME_DESIGN.md (I'll paste it) before suggesting changes. Next task: <describe it>.
When you give code, give complete files and tell me exactly where they go.
```
