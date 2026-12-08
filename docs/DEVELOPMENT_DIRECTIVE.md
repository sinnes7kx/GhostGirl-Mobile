# Ghost Girl Mobile — Development directive

Owner-approved direction, 2026-12-08. Follow the current controller scope in [GhostGirl_Mobile_Development_Plan.md](GhostGirl_Mobile_Development_Plan.md) first; this is the main design file for subsequent work. Do not start a new milestone before completing the current scope and getting user approval. The uploaded controller plan is retained unchanged as a historical document. Its old nested-project path and instruction not to relocate the project are superseded by the owner's explicit request to move the Godot project to the Git root. Use `project.godot`, `--path .` and `tests/check_resource_paths.py`. Do not change the remaining acceptance gates or declare tasks complete without evidence and approval.

## Owner's design requirements

- Use creative ways for the player to finish the stages, look at other puzzle games such as "Portal 2", "The Talos Principle 1 & 2" and many more.
- Replace "The seamstress' room" with your *hideout* where the player should have another mini game inside the game to return to and grind for. You can also use the wardrobe here and unlock themes and other stuff for your now called "Hideout".
- The animations have to feel really good and responsive, with much better sprite quality. Cosmetic items need beautiful, detailed looks. Spells should have different sounds as well.
- Create different biomes every 10th level (starts at 11). Level 11–20 = Aztec theme, a little more ruined and eerie than cartoony.
- Introduce floor traps in level 11+ (Aztec) that kill you and need to have something trigger them (can be a wire trap). We need a few death animations; if they already exist and are refined and smooth, ignore this.
- New biome and new mechanic every 10th level. Combine previous and new mechanics.
- Upgrade the quality of the game, make it clean and sad-beautiful and borderline psychedelic in a cool Alice: Madness Returns way.
- Levels need detailed backdrops. Think the spinning cog wheel level, which is really cool. Be creative and use animated things such as that.
- No SVG textures. Keep the existing art style, including the interface.
- Always finish your current scope before moving on to another step.
- No unnecessary messages or pull requests. They need to always have actual work put into them so this conversation won't go on forever.
- Stop at level 30 for now, then unlock a new mode with procedurally generated levels.
- Add more cosmetic items using the same art style, skins too. The two attached images are references for a **character skin**, not a UI remake.

- Play the game yourself and test until you get it to work, with any mission. Download the attached Linux ZIP I attached. Recognize the animations, compare it to a good implementation. Understand responsive gameplay.

## Implementation constraints and sequence

- Preserve the existing twelve room IDs, saves, approved UI and gameplay until individually reviewed changes are accepted. The owner has specified the intended biome boundaries (11–20 Aztec, 21–30 a new biome not yet chosen); existing levels 11 and 12 require a deliberate migration/design review rather than silently deleting or renumbering them.
- Use painted raster art and separate inventory icons, in-game sprites and animation layers; no new SVG game textures or placeholders. Reference skin: silver-white long hair, black lace eye covering, rose ornament, black and ivory layered lace dress, optional dark feather wings. Preserve approved Ghost Girl proportions and sprite identity. The attached wardrobe compositions are reference art only, not a request to rebuild the wardrobe UI. Actual skin requires authored compatible animation layers, not a full-character recolor. Images remain user-supplied references; no binary reference files added in this path migration.
- Hideout is a persistent return hub with the wardrobe and a repeatable minigame earning cosmetic/theme unlocks; choose the minigame only after the current scope is accepted. Keep earned rewards and visual-only cosmetics, no paid random rolls.
- Aztec-inspired ruins should introduce a readable new mechanic and telegraphed environmental traps that can be triggered by an object or wire, with fast retry and refined, non-graphic death animations. Teach new mechanics before combinations, keep room sizes compact and avoid unnecessary walking. No combat system.
- At level 21 introduce another distinct biome and puzzle verb; defer theme selection. Level 30 completion is the proposed procedural-mode unlock, with validated solvable seeds, deterministic replay and appropriate save compatibility. Do not implement these later systems now.
- Test and review before advancing. Record actual commit, engine version, checks, graphical/device limitations, and controller status. No direct main pushes or automatic merge. Consolidate real work into meaningful PRs.

## Current status

PR #54's pre-migration painted-prop revision `452f8787f155426af6cbcb638110ff6a2d29a880` passed CI run [47942805484](https://github.com/sinnes7kx/GhostGirl-Mobile/actions/runs/47942805484). This is not a new main baseline or visual/device acceptance. The project-root move and this documentation are an explicitly requested prerequisite. M01 remains awaiting a fresh baseline and user approval; M02–M07 are not approved complete. No new hideout, biome, traps, procedural mode or character skin is being claimed as implemented here.


See [M01_BASELINE.md](M01_BASELINE.md) for engine availability, observed test results and the graphical mission playtest. M01 remains open; no new gameplay scope started.


## Raster-only cosmetic requirement (owner confirmed)
Remove all 13 legacy cosmetic SVG assets and the vector fallback. Required world sprites are transparent PNGs with separate painted wardrobe cards. Do not claim a missing cosmetic works from a default or a test image. Preserve ownership and equipped indices even when local art is missing, show an explicit installation message and render no substitute accessory. Dress color variants remain existing tint variants until authored skin atlases are made; do not describe them as finished textured skins. The approved main menu and existing progression are unchanged in this scope.


- Keep approved menu, cosmetic and gameplay artwork under version control in the repository itself. No fresh checkout should depend on manually installed external texture packs. Fail CI on missing approved artwork, and render the real menus and cosmetics before acceptance.


## Editor-first authoring
Use native Godot .tscn nodes and .tres resources for authorable game visuals, animation clips, placement and settings. Scripts provide behavior, not hidden replacements for authored layout. Keep approved paintings and raster assets. New editable scene nodes must be the ones the live game uses. Document where to edit, expose visual knobs in the Inspector, and test that scene overrides survive runtime setup. Migrate incrementally rather than rewriting the campaign.
