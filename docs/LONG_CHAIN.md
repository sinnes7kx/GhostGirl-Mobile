# Wing I finale — The Long Chain (playable design greybox)

## Design intent
A bell tower with two stacked galleries, one central shaft, a counterweight circuit and a route that doubles back. The lower west entrance and upper west exit share a vertical wall; the solution goes east across the shaft, up the lift, then west across the same shaft at a different elevation. Teach spatial dependencies, not increasingly precise jumps. The current greybox uses simple slate/checkerboard surfaces and existing reusable props. It is not final painted art.

## Authored route
- Start at (120,850). Carry the loose counterweight from the lower west bank and throw it onto the broad east receiver at (1240,850). A settled weight latches; a missed throw can be recovered or respawns if it falls in the shaft.
- Swing east on the lower brass ring (910,530). Both the settled counterweight and a confirmed landing on the east bank are necessary to power the lift. The first ring remains available for retries.
- Optional pocket watch on the east bank at (1325,810). Hop onto the lift at x=1460; it raises the player from y=842 to y=390.
- Walk west along the upper gallery. Face left and cast toward the moon seal at (1140,324). This reveals the upper ring (910,70) for six seconds. Recast freely after expiry. An active tether survives expiry. The lower ring cannot steal targeting while upstairs; it becomes targetable again below.
- Swing west to the upper west gallery. A confirmed upper landing opens the west gate at x=190. Exit at x=0–110. The room remains replayable; the watch persists. Falls reset position and in-flight traversal flags, not latched mechanisms.

## Next art and design pass
Original bell-tower painting: vertical stained-glass lancets, suspended bells, brass counterweight chains, rose-covered masonry, moonlit void, warm amber sconces. Separate foreground gallery surfaces, lift, counterweight, seals and anchor sprites. Avoid baked-in characters or playable geometry; use clear foreground edges and restrained background contrast. Add a dedicated overview camera moment only if phone testing shows orientation issues. Do not add a combat or precision timer challenge. The Memory Chest and one-time wing completion reward need their own persistent progression implementation; this draft ends at the existing preview completion menu, with no chest roll.

## Verification
Godot 4.5.1: `godot --headless --path game --fixed-fps 60 res://tests/long_chain_test.tscn` after import. 17 checks passed, including full input-driven pickup, throw, east swing, lift, cast, expiry/recast, west swing, exit, watch and replay. The 19 Moon-lock checks also passed. Local fixture uses real player, crate, lift, hook, gate, plate, HUD and watch scripts with simplified Room/Block/Zone and stub cosmetics/reward services; no full untouched repository or phone test. The branch deliberately leaves final art and wing reward pending.
