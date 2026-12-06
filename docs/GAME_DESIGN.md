# Ghost Girl: Rose & Clockwork — design doc (v0.1)

*Working title. A short mobile puzzle-platformer about a pale ghost girl who still reaches for the things of
this world.*

## 1. Format: a 2D side-scroller (recommended)

**Pick: a 2D side-scroller with layered parallax, lighting and particles for depth ("2.5D look,
2D rules").** Not true 2.5D (3D world, 2D movement).

Why this suits mobile and this game:

| Concern | 2D side-scroller | True 2.5D |
|---|---|---|
| **Rose Hook readability** | A swing arc and chain length read clearly in profile; the player sees the whole pendulum. | Depth makes distance hard to judge on a 6" screen; hook aim needs a depth helper. |
| **Throw arcs** | A dotted arc is exact, so you can solve puzzles by eye. | The arc foreshortens; landing spots are ambiguous. |
| **Touch controls** | Movement is one axis (left/right), so a thumb drag is enough. | Needs a full virtual stick or tap-to-move. |
| **Your art** | The concept sheets and the existing sprite sheets are already painted 2D. They drop straight in. | Needs 3D models (the Blender ghost-girl tests) plus a matching shader style. |
| **Battery, heat, APK size** | GL Compatibility renderer, sprites, cheap. Runs on old Android phones. | Real-time 3D lighting costs battery. Low-end devices struggle. |
| **Scope for one dev** | One room takes about a day to greybox. | Each room needs modelling, lighting and camera work. |

You keep "depth" through 3–4 parallax layers (moonlit castle → arches → room → foreground
roses/chains), 2D lights for spells, and soft fog. The old project's 4-direction art is still useful:
front and back frames work for doors, stairs and cutscene beats.

**Orientation:** landscape, 16:9 base (1280×720 canvas, `expand` aspect so 19.5:9 phones show
more width rather than black bars).

## 1b. Art direction: borrow the look, not the horror

Inspirations (**art style only**): *Alice: Madness Returns*, *Fear & Hunger 1 & 2*, *Bloodborne*. This is
**not a horror game.** No gore, no jump scares, no body horror, no chase sequences. The mood is
melancholic, eerie-beautiful and quietly sad, sometimes tender.

| Source | What we take | What we leave |
|---|---|---|
| Alice: Madness Returns | A storybook world gone strange: impossible architecture, floating set pieces, bold accent colours on dark scenes, a Victorian doll silhouette, each wing with its own surreal theme (clockwork, tea-and-lace, rose garden, drowned library) | Violence, gore, the combat focus |
| Fear & Hunger | A hand-inked, slightly grimy texture. Oppressive, cramped dungeon rooms. Muted ochre, rust and bone tones. Unsettling, folk-strange ornament. | Cruelty, grotesque content, punishing randomness |
| Bloodborne | Victorian gothic architecture: spires, iron fences, cathedral wards, gas lamps, fog, moonlit skylines, cloth and lace in silhouette | Monsters, blood, the threat tone |

**Rules that come from this:**

* **Palette:** 80% desaturated violet, slate and bone. 15% warm lamp ochre. 5% rose red (only for
  interactive or meaningful things such as the Rose Hook, plates, collectibles). Moonlight is the only cool
  light.
* **Readability first:** gameplay objects get a clean silhouette and a soft rim light. Grime and
  ornament live in the background layers.
* **Each wing is one surreal idea:** *Clockwork Nave* (giant watch parts), *Lace Conservatory*
  (glass roses, tea sets), *Drowned Library* (floating books, ink water), *Moon Cathedral*
  (inverted spires).
* **Texture:** painted with visible ink linework (the Fear & Hunger roughness), kept soft so it stays
  friendly. Lace, cracked plaster and tarnished brass appear everywhere.

## 2. Pillars

1. **Every puzzle is solved with her hands.** Hook, carry, throw, push, cast. There is no combat in the
   first playable. Threat comes from the environment (pits, crushing clockwork, darkness).
2. **Small rooms, clever combos.** Each room is one screen to 1.5 screens. It teaches or remixes one
   ability interaction. Solvable in 1–4 minutes. Perfect for a bus ride.
3. **Melancholy, not misery.** Soft failure (she fades and reforms at the room door in about 1s), no lives,
   no timers by default.
4. **The wardrobe is the long tail.** Puzzles end. Collecting rare, lovely cosmetics keeps people
   coming back. Cosmetics are **purely visual, forever.**

## 3. Core loop

```
 enter room ─► read the room (what is hookable / heavy / dark?) ─► experiment ─► solve
     ▲                                                                       │
     │                                                                       ▼
 wear new look ◄── open Memory Chest (rolled cosmetic, odds shown) ◄── earn chest / pocket-watch keys
```

* **Moment-to-moment (seconds):** move, hook, carry, throw, cast. Physical, tactile, with juicy
  feedback (petal bursts, chain rattle, a soft "tick" when a plate is weighed).
* **Room (minutes):** a puzzle with one intended solution and usually one "clever" alternative.
* **Session (10–20 min):** 3–6 rooms of a wing. A Memory Chest at the end of each wing.
* **Long tail (weeks):** complete wardrobe sets, chase Moonlit and Eternal variants, show off
  your look in a photo mode.

## 4. Abilities

| Ability | Input (touch) | What it does | Puzzle verbs |
|---|---|---|---|
| **Walk / jump** | Drag left thumb; tap ⤒ | Short, floaty ghost hop (no double jump) | Reach ledges, cross small gaps |
| **Rose Hook** | Tap 🌹 = auto-target the highlighted hook point. Drag from 🌹 = manual aim. | Throws the rose on a spectral chain (range ~5 tiles). **Ring/anchor → swing.** **Light object → pull it to you.** **Heavy object → pull yourself to it.** | Swing over pits, yank crates off ledges, pull levers from afar, zip to heavy anchors |
| **Carry / throw** | Tap ✋ near an object to pick it up. Tap again to throw (an arc preview shows while carrying). Hold ✋ to set it down gently. | Lifts light objects (crates, lanterns, gears, watches) | Weigh plates, break glass, deliver items across gaps, jam clockwork |
| **Push / pull** | Walk into a heavy block | Slow push. A hooked block can be pulled. | Build steps, block beams, slide under timers |
| **Spellweaving (moon-orb)** | Tap ☾, then tap a glowing sigil, or hold to channel | Moonlit burst: **light** (reveals hidden ledges, scares shadow moths), **unlock** (moon-locks), **animate** (wakes clockwork for a few seconds) | Timed paths, reveal hidden hook points, power moon-doors |

Spellweaving is **not in the first prototype code.** It is designed here so rooms reserve space for it.

### How abilities combine (the puzzle grammar)

* **Hook + throw:** pull a crate off a high ledge, then throw it across a gap onto a plate.
  *(the starter room)*
* **Hook + carry + swing:** you cannot swing while carrying, so throw the lantern across first,
  then swing after it.
* **Throw + hook:** throw a crate so it lands **on** a hook target, which makes it heavy enough to
  zip to.
* **Spell + hook:** a moon-burst reveals a hidden hook ring for 6 seconds. Swing before it fades.
* **Push + hook:** push a block under a ring so the swing clears a spike row. Or hook the block
  from below and pull it down as a step.
* **Throw + clockwork:** throw a gear into a stopped clock and the floor rotates 90°.
  (The pocket-watch motif becomes a mechanic.)
* **Carry + darkness:** a lantern you carry lights a radius. A shadow moth hides from it. Drop the lantern to
  pin the moth while you work.

## 5. Ability-driven puzzle examples

1. **The Weighed Door** *(first playable, built in the prototype).* A gate guards the exit. Its pressure
   plate sits **across a pit**. The only crate is on a ledge too high to climb. A hook ring hangs over the
   pit. *Solution:* hook-pull the crate down, carry it to the pit edge, throw it onto the plate (the gate
   lifts), swing across on the ring, walk out. *Lesson:* hook pulls objects, throw arcs, swing.
2. **Second Hand.** A huge clock face is the floor. Its minute hand is a moving platform that only ticks
   while a gear is in the mechanism. Throw the gear in, ride the hand up, then hook the gear back out so the
   hand stops at the right "time" (the hour you need is the height of the exit door).
3. **The Lantern Bride.** A dark gallery with a sleeping shadow moth on the hook ring. Carry the lantern
   under the ring to make the moth flee, but you cannot swing while carrying. Throw the lantern onto a
   candle-hook above the ring, then swing in its light.
4. **Checkerboard Sacristy.** A checkerboard floor where black tiles drop when weighed. Push two crates
   so that a diagonal of white tiles stays safe. Hook yourself to the heavy font for the last gap.
5. **Moon-lock Conservatory.** A greenhouse of glass roses. A moon-burst unlocks the glass door, but the burst
   also shatters thin glass. Throw the watch-weight on the far plate **before** casting, or the plate's
   glass cover breaks and the weight falls through.
6. **The Long Chain (wing finale).** Several rings at increasing distance. Each swing must release at the
   peak to reach the next. A lantern you threw earlier marks the safe landing. Mastery, not new rules.

## 6. Cosmetic collection: "The Wardrobe of Memories"

### What players collect

Purely visual items in **slots**: **Dress**, **Hair ribbon / headpiece**, **Rose Hook skin**
(head + chain), **Spell glow** (moon-orb colour and particles), **Trail** (footstep petals / mist),
and **Companion** (a tiny mote, moth or clockwork bird that only follows her). Each slot changes how she
*looks*. **No item changes hook range, speed, puzzles or anything else.**

### Rarity tiers

| Tier | Colour cue | Base chance per roll | Presentation |
|---|---|---|---|
| **Faded** | ash grey | 52% | Plain card, soft paper rustle |
| **Lace** | bone white | 28% | Lace border, small petal puff |
| **Rose** | deep rose red | 13% | Rose vine frame, petals fall |
| **Moonlit** | silver-violet | 5.5% | Moon halo, chime, slow reveal |
| **Eternal** | antique gold + clock hands | 1.5% | Clock hands spin to midnight, stained-glass flash, unique sound |

### The roll: base item + traits

A roll picks an **item** (weighted by tier) and then rolls **traits** on it, the part collectors chase.
This is the best idea from the 2D-Game "collector roll code", now with 3 traits instead of 10:

* **Tint:** one of the item's palette variants (common → rare variants).
* **Wear:** *Pristine / Mended / Moth-kissed / Tear-stained*. Visual aging, not quality.
* **Shimmer** (rare, ~1 in 40): an animated sheen that only appears on Moonlit+ lighting.

Each owned copy has a short **Roll Code** like `RC-7F3A-ROSE-M2` that encodes item, tint, wear and
shimmer. Players can share it to brag. It is a fingerprint, never an ownership token or a tradable asset.

### How drops are earned (play, not pay)

* **Memory Chest** at the end of each wing (guaranteed, 1 roll).
* **Pocket watches** hidden in rooms (optional, clever-solution secrets). **3 watches = 1 roll.**
* **First-time solve with the "elegant" alternative** gives +1 watch. It rewards creativity.
* **Daily "Moon Phase" room**, a remixed room per day, gives 1 watch. **No streak penalty.**
* **Pity, shown openly:** a Rose-or-better is guaranteed within 10 rolls, Moonlit-or-better within
  40. The counter is visible in the wardrobe.
* **Duplicates are never wasted:** duplicates become **Thread**. Thread lets you **choose** a specific
  item you have already seen (crafting), so completion is always reachable by play.

### Ethics rules (non-negotiable)

1. Cosmetic only. Never power, never time-savers that matter, never puzzle hints for money.
2. **Odds are shown** on every chest, before you open it, including trait odds. They are the same for
   free and paid rolls.
3. **Rolls are never sold.** Money buys specific, visible items (see §6b), so nobody must gamble for
   a look. This also avoids the loot-box laws in Belgium and the Netherlands and the platform rules
   that require odds disclosure.
4. Pity timers and Thread exist so bad luck has an end.
5. No fake "near miss" animations. The reveal shows what you got, honestly.

## 6b. The cosmetic store: how a shop fits a single-player puzzle game

The trick is to make the store **a place in the world, not a pop-up.** The store never appears during a
puzzle, never interrupts a fail, and is never shown as an "offer" after a loss.

### In the fiction: *The Seamstress's Parlour*

Between wings, Ghost Girl returns to a small **hub room**: a candle-lit attic with a mirror, a wardrobe,
and a faceless seamstress mannequin who "remembers" clothes from her past life. The hub has three stations:

| Station | What it is | Money? |
|---|---|---|
| **Mirror** | Wardrobe / dress-up and photo mode. Try on anything you own. | No |
| **Memory Chest** | Open earned chests (watch keys). Odds shown. | **Never** |
| **Seamstress** | The **store**: a rotating rack of specific items with fixed prices, plus Thread crafting. | Yes, for direct items only |

The pause menu also has a "Wardrobe" button, so players do not have to walk to the hub, but the store
itself lives only in the hub. This is a calm, diegetic space, not a menu that ambushes you.

### What is for sale

1. **Supporter Edition** (one-time, around €4.99): removes nothing (there are no ads) and unlocks the
   *Supporter* dress set + a gold-thread hook chain + a thank-you letter in the attic. The goodwill purchase.
2. **Direct items** (around €0.99–€2.99 each): specific items with a **fixed look** (the store variant
   always has a set tint and Pristine wear). What you see is exactly what you get.
3. **Wing sets** (around €3.99): all store items themed on a wing, at a bundle discount.
4. **Optional chapters** (later): new wings as paid DLC, if the game grows.

**Not sold:** rolls, watch keys, Thread, Shimmer, Moonlit/Eternal *rolled* variants (those must be found
in play, which keeps them meaningful), hints, skips, energy. **No premium currency:** every price is in
real money from the store, so players always know what they pay.

### Store UX rules

* The store shows **"Owned"** clearly and never sells something you already own.
* A **Restore purchases** button (required by Apple, and good practice anyway).
* **Try before you buy:** tapping an item puts it on her in the mirror right away.
* No countdown timers, no "only 2 left", no red badge spam. A small "new" thread on the
  seamstress when the rack rotates (weekly) is enough.
* Under-16 / parental settings: purchases go through the platform's own family controls.

### Technical implementation (Godot 4.7)

* **Android:** Google Play Billing through the Godot Android plugin
  (`godot-google-play-billing`, installed as an Android plugin in the export). Products are
  *non-consumable* ("in-app products", one-time) → the item's `sku` field.
* **iOS:** StoreKit through a Godot iOS plugin (the official `godot-ios-plugins` *InAppStore*).
* **Code shape:** one `Store` autoload with a small interface (`is_available()`, `products()`,
  `purchase(sku)`, `restore()`, signal `purchased(sku)`). Platform backends sit behind it. On desktop or
  when billing is not configured it reports **unavailable**, and the UI says "Store not available on
  this device" instead of showing fake buttons. *(The prototype ships this interface and the
  unavailable backend only.)*
* **Ownership:** non-consumables are restored from the platform. Keep a local cache in `user://`, but
  the platform is the source of truth. Without a server you accept a small cheating risk. That is fine for
  cosmetics in a single-player game. Add server-side receipt validation only if you add accounts or cloud
  sync.
* **Before you can sell anything:** a Google Play Console developer account (one-time fee), an Apple
  Developer Program membership (yearly), a merchant/payments profile, and a privacy policy page. Prices
  are set per product in each console.

## 7. Mobile UI and touch controls

* **Left thumb:** a floating movement zone covers the left 40% of the screen. Touch anywhere to place
  the pad and drag left/right. Drag up past a threshold to jump (optional, also a button).
* **Right thumb:** an arc of 3 big buttons (⤒ jump, 🌹 hook, ✋ hand) plus ☾ spell when unlocked.
  Buttons are at least 88 px (about 12 mm) with a 16 px gap.
* **Auto-targeting:** the best hook target in front of her glows. Tap 🌹 to use it. Drag from 🌹 to aim
  manually (a slow-motion aim line, 30% time scale).
* **Context hand:** ✋ changes its icon: pick up, throw, set down, interact.
* **Top bar:** pause (left), room name (centre), pocket watches found x/y (right).
* **Safe areas:** respect notches through `DisplayServer.get_display_safe_area()`.
* **Accessibility:** hold-vs-toggle options, button scale and opacity slider, left-handed mirror, reduced
  particles, colour-blind rarity cues (tiers also differ by **frame shape**, not only colour).

## 8. Scope

### First playable (the prototype in `game/`), deliberately tiny

* One room: *The Weighed Door*.
* Walk, jump, Rose Hook (swing on rings + pull light objects), carry, throw with arc preview.
* Pressure plate → gate.
* Touch controls (also keyboard for desktop testing).
* Cosmetic data model + seeded roller + reveal panel when the room is solved. No art per cosmetic yet;
  the dress tint is applied to prove the pipeline.

### Vertical slice (next)

* 1 wing: 6 rooms (puzzles 1–6 above), parallax castle, 2D lights.
* Spellweaving (light + unlock).
* Wardrobe screen with 12 items across 3 slots, pity counter, Thread crafting, local save.
* Audio: chain rattle, petals, clock ticks, a soft piano loop.

### Not now

Combat, open world, inventory grids, 8-direction movement, online, trading, monetisation.

## 9. Lessons from the 2D-Game repo

* **Different direction on purpose:** 2D-Game is a top-down RPG with combat. This game is a **side-view
  puzzle platformer** with no combat. No code or scene structure carries over; only art and lessons do.
* It grew to **~500 scripts / 72k lines / 1.2 GB** with combat, RPG stats, towns, many weapon
  systems and dozens of patch manifests. That is too much surface for one dev on mobile.
* **Keep:** the gothic tone, the seeded cosmetic idea, the painted sprite sheets (the prototype reuses the
  right-facing walk/idle strip of *Ghost Girl - Walk - Idle (Hook).png*), GL Compatibility renderer.
* **Change:** no version numbers in file names (`_v187.gd`): git history is the version.
  Each system lives in one file. Rooms are scenes. A feature is done when it is played on a phone, not
  when a manifest exists.
