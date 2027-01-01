# The Seamstress's Parlour

The first inter-wing cosmetic hub, with original painted attic artwork and the existing Ghost Girl sprite atlases. Open `game/rooms/seamstress.tscn` using F6 or visit from the Memory Chest after revealing a room reward. Because the complete wing sequence is not in main yet, this is a temporary route; Leave returns to The Weighed Door. The hub grants no rolls.

- A/D or arrow keys move the girl; tap the floor to move on touch screens.
- Mirror moves her toward the mirror and restores the equipped look.
- Wardrobe shows every cosmetic; ones not yet owned can be tried on, secret hooks stay a question mark. Wear uses the existing Cosmetics equip/save API.
- The look is shown in 3D (`ui/wardrobe_stage_3d.gd`): drag to turn, pinch or scroll to zoom, double tap to reset. The view button switches to the flat mirror.
- With her rigged model at `art/player/model/ghost_girl.glb` she turns all the way round. That file is git-ignored and must not be committed. Without it, or with a hairstyle or shoes on, she is raised from her sheets and turns 38 degrees either way.
- The five cards of the first Wardrobe screen go through the default, her own pieces, then those she has not found yet: faded, named with their tier, and "Not found yet" on the button. Secret pieces stay hidden. Companions, dresses, hair and shoes are under All cosmetics. Check: `tests/wardrobe_cards_test.tscn`.
- Card icons in `art/parlour/wardrobe/` and the collection's frames are made by `tools/wardrobe_cards.py`.
- Seamstress shows the current Store product catalog. An Owned stamp means the exact fixed look is already collected; earned variants are not falsely stamped.
- Try on is non-destructive. Dress previews use the original sprite with the existing tint approximation. Other item previews display their illustrations, not newly authored equipped animations.
- The Moth-wing Dress's €1.99 is a planned price from the design brief. The hook price is unconfigured. Billing and restore controls are unavailable; no payment is attempted and no ownership is granted.
- The rack, mannequin and wardrobe are painted scenery. The Memory Chest button opens chests she has earned (docs/MEMORY_CHESTS.md).

## Tests

Godot 4.5.1 isolated hub fixture: texture import, OpenGL rendering and 8/8 automated assertions passed using stand-ins for the Store/Cosmetics autoloads and a fixture atlas extracted from the provided sprite sheet. The production scripts and art blobs were hash-verified against those local files. The full game and phone interaction have not been tested end-to-end. To run the regression scene using the actual project, import the project and run:

```sh
godot --headless --path game -s res://tests/seamstress_test.gd
```

The existing character texture files are unchanged. No monetized randomness, sale banners, timers, purchase grants or gameplay bonuses were added.
