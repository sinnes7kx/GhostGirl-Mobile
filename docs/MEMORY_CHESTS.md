# Memory Chests

A chest drops where a random cosmetic used to be handed over directly. It is closed until she uses her
hand on it (K, F, a tap or a click on Open), shows its exact odds first, then opens and shows its piece.

| How a chest is earned | How often |
| --- | --- |
| Leaving Lantern Bride, Second Hand or Velvet Reversal her own way | Once per room, something new while there is any |
| Every third pocket watch, hidden ones and one for each day's Daily Moon Circuit | Repeats through the daily room |
| Finishing every room of a wing (rooms 1-6, 7-12, 13-20) | Once per wing |

- An ordinary clear without a new chest still goes straight on to the next room.
- A chest is saved in `wardrobe.json` the moment it is earned. Restarting, leaving, or "Save for later" keeps it for
  the Memory Chest button in the Wardrobe and the Parlour. What is inside is decided on opening.
- Progress from before the chests counts; a surprise already received is not given twice.
- Fixed rewards (gowns, the Pale Moth and Nocturne wings, spore pieces, prestige hooks) do not go through chests.
- The wardrobe has no size limit. A second copy of the same look becomes Thread, as before.
- Pieces without a finished wearable painting are left out and the odds shown are adjusted. Eternal holds the Dark Matter Hook, the Keeper of Hours Orrery, the Soul Reaper and the Rose Scythe (long scythes) and the Little Reaper (a pet seen from all round).
- Chests are never sold.

Code: rules in `autoload/cosmetics.gd`, the prop in `props/memory_chest.gd`, the sequence in `ui/chest_offer.gd`,
the odds plate in `ui/reward_panel.gd`. The two paintings in `art/memory_chest/` are cut from `art/parlour/attic.jpg`.

## How it opens

The chest presses itself down and knocks. With every knock the light in its seam climbs one rarity, until it stops at
its own. Then the lid is thrown back, the box jumps, dust rolls out from under it and light and painted pieces fly up.
The great moment is the find itself (`ui/new_item.gd`): a wave bends the whole picture, silk and rays of light flood the
screen and painted confetti bursts out, hangs in the air and then flutters slowly down for as long as the card is open.

| | Faded | Lace | Rose | Moonlit | Eternal |
| --- | --- | --- | --- | --- | --- |
| Chest: builds up / rests before the card (s) | 0.34 / 0.34 | 0.44 / 0.38 | 0.62 / 0.42 | 0.84 / 0.48 | 1.10 / 0.55 |
| Opening sound / reveal sound (s) | 1.1 / 0.9 | 1.5 / 1.45 | 2.0 / 2.0 | 2.7 / 2.55 | 3.6 / 3.1 |
| Confetti | 14 glows | 36 sparks | 90, crimson petals | 140 and 40 more, violet petals | 210 and 118 more, golden gears and numerals |
| Full-screen light | a breath | soft | strong | stronger, colours split | strongest, gold, rose and violet |
| Shine on the item | none | none | passing gleam | gleam, rim of light | flowing gold, rim, winking sparks |

- Eternal has a grand moment of its own, Moonlit about half of it and Rose a touch (`GRAND` in `effects/rarity.gd`): half
  a second of dark while everything is drawn in, then a slam with two waves, deep red and gold light, a great painted
  sign behind her (the orrery, the moon ring), a moment of slowed time and a second volley out of the lower corners.
- Another tap (or the hand key) throws the lid open at once; one more goes straight to the find.
- All rarities share **one** voice. The opening is a heavy low blow, then a harp figure and a breathy choir; rarer is
  higher in pitch, longer and deeper underneath. Around it are a latch, a hinge, a hum (`gather`) as long as the build-up
  and the `reveal`. They are made by `tools/audio/make_chest.py`; `HOLD` there and in `props/memory_chest.gd` must match.
- Shaders: `effects/find_storm.gdshader` is the full-screen moment, drawn only for its first three seconds.
  `effects/confetti.gdshader` moves every piece by itself in one draw call, nothing is rebuilt.
  `effects/rarity_light.gdshader` is the light from the chest and behind the find. `effects/rarity_shine.gdshader` is the
  shine on the item, on its card and on her own Rose or better pieces in the Wardrobe's collection. What she wears in the
  rooms does not shine. `effects/rarity.gd` holds the values.
- `art/effects/confetti_*.png` are the painted trails from `art/parlour/world`, imported with mipmaps.
- The chest is 66 wide in a room (it was 104). Hidden watches are drawn 24 x 30 (they were 64 x 80) and are still picked
  up within 45 of her middle. The trophy watches in the Parlour's cabinet are 46 tall.

The main menu's Wardrobe leads into the Seamstress's room; her collection opens from the Wardrobe button there.

## Testing

`tests/chest_rarity_test.tscn` opens all five; run it in a window with `-- --shots=<folder>` to save pictures.

Debug builds (the editor and debug exports) have a **+ Chest (test)** button in the Parlour, the Wardrobe and the pause
menu, and **F9** does the same anywhere. It is `ui/chest_tester.gd`, added by `autoload/controls.gd`; release builds never
have it. Test chests are extra and use up no earned chest, but what is opened is really added to that wardrobe save.

**Get all cosmetics (test)** sits under it and gives one of every piece she is missing. The first press keeps the wardrobe from before as `wardrobe.json.before_all` beside the save.

## Common pieces

Faded is rolled by about half of all chests, so it needs the widest choice. It has twelve pieces: the Ash-grey Mourning Dress, six from the cosmetics studio (Blue Stars, Black Dot, Violet Braid, Little Black Horns, Night Horns, Sky Tiara), and five simple ones that used to be Lace (pigtails, bob, Rose Spark, Moon-satin Bow, rose petals). Pieces already owned keep the tier they were found with.
