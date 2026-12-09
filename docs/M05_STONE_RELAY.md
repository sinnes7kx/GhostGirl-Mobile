# M05 development prototype: Sunken Ziggurat stone relay

Reviewed base: main b08b72bb7214381c92bb173439a878ffc6a630ca (PR #71 merged). M04 physical Android acceptance remains deferred because the owner does not have an Android phone; the prototype is isolated from campaign progression and is not an approval of the mobile release gate.

## Try the room

Open `rooms/prototypes/stone_relay.tscn` in Godot 4.5.1 and press F6 (Run Current Scene). The chamber is not reachable through the 12-room campaign or included in its records. Walk to the stone and tap the hand action (F or K on keyboard) to carry it. Move beside socket I, face its centre and hold Hand to set the stone down. Wait until it is fully seated and still for 0.30 seconds. Repeat at II and III. A charged socket retains its charge and glow when the stone leaves it. Placing the stone on the wrong socket does not consume a charge or reset prior ones. All three unlock the gate; walk to the far exit. F1 or the existing restart button reloads the scene. The prototype uses an isolated HUD completion handler instead of awarding rewards or advancing the campaign.

## Scope and art

An untimed teaching chamber with no enemies, new save data, campaign IDs or physics modifications. The existing painted Aztec gate, plate and stone are used through the existing biome selectors. The native editor scene uses an independently editable, provisional carved-stone material layout. No checkerboard, decorative cogs or reused complete backdrop; however the wall and piers still use existing repeated textures. This is a mechanic prototype, not an original finished temple painting. The background, floor, architecture and environmental dressing require a dedicated coherent art pass and owner review before campaign integration.

## Evidence

Actual Godot 4.5.1.stable.official.f62fdbde1, local earlier uploaded archive with merged shortcut/audio behavior and the eight M03 PNGs applied. This is not a full fresh checkout of latest main. All five new scene/script/test blob hashes were verified equal to the locally tested files.

- Headless solve test: 22/22 checks, zero failures.
- Graphical run (Linux GL Compatibility, Mesa llvmpipe): 24/24 checks including two real rendered captures.
- Test uses movement and hand input without teleporting the player or stone to solve the puzzle; checks wrong order, carry-over, persistent glows, gate, exit, unchanged record/ownership and actual F1 reload.
- Clean branch CI and human playtest remain required; no physical Android test or performance claim.

`godot --headless --path . --fixed-fps 60 res://tests/m05_stone_relay_test.tscn`

Optional graphics capture: set GHOST_GIRL_RELAY_CAPTURE to an existing output directory, run the same fixture without --headless using GL Compatibility. Captures are on demand, not a performance benchmark. Use disposable user data for tests.

Do not add this room to the campaign until the mechanic, actual artwork and reset behavior are approved. Do not advance to M06 without owner review.
