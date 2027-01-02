# Sound, impact and light

**Sound.** `tools/audio/make_sfx.py` synthesizes every effect (44.1 kHz mono, original, no recordings). `effects/gameplay_feedback.gd` plays them through eight positional voices owned by the player; `TAKES` lists the cues with several takes, played in turn, and `LEVELS` their volume. `GameplayFeedback.play_over` is for moments that outlive a room (finishing it, a record). Things that travel use `effects/moving_sound.gd`: a jolt, a loop, a knock. `player/hook_audio.gd` holds the hook's own cues and the rustle of the chain, which follows its speed. Landing is deliberately soft. The effects have been measured, not yet judged on a phone speaker.

**Impact.** The hook's bite is the strongest hit: four ticks held still, sparks (`effects/spark_burst.gd`), a ring of light and a small camera kick, all on the contact frame; a press during the hold is never lost. Crates lean, squash and knock by how hard they land. Physics interpolation is on, so movement is drawn between ticks on fast screens; call `reset_physics_interpolation()` after a teleport.

**Gates.** `is_open` means the condition is met; the bars glow and rise once she is within `approach_distance`. Set it to 0 for inner gates that light or props pass through.

**The clever way out.** Leaving a room whose `Gate` is still shut sets `Room.off_route`: its own sound and title, and the first time the Black Rose Gown (`Cosmetics.check_shortcut_reward`), introduced by `ui/new_item.gd`. In The Weighed Door it is the ordinary second ring: one swing falls short of the gate, a second, bigger one let go high clears it. A room with `shortcut_surprise` on (Lantern Bride, Velvet Reversal) also gives one random Memory Chest piece she does not have yet, once (`Cosmetics.check_shortcut_surprise`). Rooms without that route keep their own exit rule.

**Moon arc.** Throwing an object, throwing the hook (on the ground or in the air) and casting draw a thin streak of moonlight behind her hand (`effects/moon_arc.gd`, `MoonArc.follow`). Its shape is the path of her hand in that very animation, read from the `grip` points in `player/ghost_girl_sheets.gd`, and its tip keeps to the cell on screen. A spell gives it the colour of the equipped spell. It stays behind her and is gone 0.18 s after the swing. It is never part of her sheets; new sheets only need correct `grip` points, and `MoonArc.SWINGS` says which part of each clip is the swing. Checked by `tests/throw_arc_test.tscn`.

**Eternal hooks.** Keeper of Hours, Dark Matter, Soul Reaper and Rose Scythe each bring a chain and a strike that match their head; every other hook keeps the silver chains and the sparks. `chain` and `strike` in the catalogue (`autoload/cosmetics.gd`) hold the colours and the kind. The chain (`effects/hook_chain.gd`, `hook_chain.gdshaderinc`) reads the greys of the painted links as reflections: gold with a moonstone light that ticks from link to link (`motion` 1), black iron and blood rose that beats like a heart (2), chrome violet with gliding reflections (0), rose gold on which buds of light open (3). The strike (`effects/eternal_strike.gd`) is one square with one shader and lasts 0.8 s: a watch dial whose hands jump (`strike_dial`), a fall inward and a burst of thorns (`strike_collapse`), two crescent cuts and rising souls (`strike_souls`), a rose that opens and drops its petals (`strike_bloom`). In the Wardrobe the chain hangs from her hand in both views, and trying the hook on shows its strike once. An Eternal hook ignores the silver `chain_variant` rolled with it; old saves keep the value.

**Light on rare pieces.** `Cosmetics.shine(id)` turns two catalogue fields into shader values, and `effects/drifting_piece.gd` (`lit`, `apply`) hands them to every place that draws a cosmetic. `drift` makes a piece prismatic: bands of colour pass over it in that many seconds, whatever its rarity. `living` with `light` (its colour) is for Moonlit and Eternal pieces: `clockwork`, `void`, `flame`, `dust` or `gleam`; Moonlit is gentle (0.6), Eternal full. It is all in `effects/colour_drift.gdshaderinc`, without texture reads, and keeps light and dark close to the painting. Trails take their colours from the same fields, particle by particle. Checked by `tests/rare_cosmetics_test.tscn`, in a window; `GHOST_GIRL_PART` (`looks`, `hooks`, `stage`) splits it into three.

**Hook launch.** On the ground she lifts the hook with cells of `hook_use` and pushes it forward over her head with cells of `spell_cast` (`player/hook_action_animation.gd`: `RAISE`, `RAISED`, `PUSHED_FROM`). The windup still takes 0.15 s, so reach and timing are unchanged. In the air she keeps `hook_air`. The Eternal scythe (`hook_soul_reaper`) is drawn from 48 sides by `tools/character/studio/pet.py`: it rolls in her fist (`held_hook.gdshader` blends the two nearest views after fitting their height, so it moves on every frame), whirls in flight, and the Wardrobe's 3D view shows the model itself (`hook_soul_reaper_model.glb`, which is kept out of the public repo; without it one painted view is shown). Checked by `tests/turning_scythe_test.tscn` and `tests/hook_action_test.gd`.

**Secrets.** `props/hidden_petal.gd` marks a high route with a glint and a falling petal and pays 10 thread once. A found secret leaps into the screen by `ui/secret_prize.gd`; a record flashes by `ui/record_flash.gd`. Neither stops play.

**Metal and iron.** `tools/level_art/ring3d.py` renders the hook ring (24 angles) and chain, `spikes.py` the spikes. `clean_props.py` made the earlier painted ring, kept in `art/weighed_door/painted_ring`.

## Shadows on the floor

`GroundShadow.under(body, width, lower_edge)` (`effects/ground_shadow.gd`) lays a soft shadow on the floor below her,
crates, moonstones and the sacristy blocks. It shrinks and fades with height, follows a thrown thing along the ground
and ends where the floor ends. It is only drawn; nothing collides with it.

## Mist from outside

`effects/window_mist.gdshader` lets night mist swell in from a point outside and sink over an edge (`sill`). The Weighed
Door has two: `MistWindow` comes through the great window, behind the columns, and `MistPit` spills down into the pit.
Both stay behind her, the rings and the spikes. `density` sets how thick each one is.

## Portals

`kit/portal.tscn` (pink) and `kit/portal-b.tscn` (blue, inherits the pink one and changes only its colours) are linked
through `linked_portal`. Falling into one throws her, or a crate, out of the other at the same speed; `min_exit_speed`
carries a slow step through. A portal faces along its own +X: rotate it -90 degrees and put its origin on the floor line.
Both ends swell with light and play `portal_in` (a soft falling note) and `portal_out` (the same note rising).

Never put `kit/kit_preview.gd` on a portal's picture. That script is for editor-only drawings and hides its node in play.
`tests/portal_test.tscn` checks visibility, both directions, speed, sounds, stepping in and crates.
