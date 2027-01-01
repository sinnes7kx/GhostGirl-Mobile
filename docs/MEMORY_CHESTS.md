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

## Testing

Debug builds (the editor and debug exports) have a **+ Chest (test)** button in the Parlour, the Wardrobe and the pause
menu, and **F9** does the same anywhere. It is `ui/chest_tester.gd`, added by `autoload/controls.gd`; release builds never
have it. Test chests are extra and use up no earned chest, but what is opened is really added to that wardrobe save.

**Get all cosmetics (test)** sits under it and gives one of every piece she is missing. The first press keeps the wardrobe from before as `wardrobe.json.before_all` beside the save.

## Common pieces

Faded is rolled by about half of all chests, so it needs the widest choice. It has twelve pieces: the Ash-grey Mourning Dress, six from the cosmetics studio (Blue Stars, Black Dot, Violet Braid, Little Black Horns, Night Horns, Sky Tiara), and five simple ones that used to be Lace (pigtails, bob, Rose Spark, Moon-satin Bow, rose petals). Pieces already owned keep the tier they were found with.
