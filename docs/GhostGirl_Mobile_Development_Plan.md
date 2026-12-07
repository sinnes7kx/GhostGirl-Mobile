# Ghost Girl Mobile — Controller development plan

Repository: https://github.com/sinnes7kx/GhostGirl-Mobile
Reviewed main commit: `767ca4b156b350425f55da7e245885f7493ecd90` (repository inspection only; no new tests run).

## Project memory
Ghost Girl: Rose & Clockwork is a landscape 2D side-view mobile puzzle-platformer, not the top-down RPG. Work in sinnes7kx/GhostGirl-Mobile, with game/project.godot as the Godot project. Preserve approved painted character art, saturated full-width menu, puzzle physics, progression IDs and existing wardrobe saves. Keep rooms small, readable, melancholic and nonviolent; no combat or open-world RPG systems. Use separate painted raster gameplay sprites and icon art, not new vector-looking placeholders. Cosmetics are visual only; random rewards are earned, never sold. Ordinary puzzles are untimed; optional stopwatch routes must remain fair. Use small reviewed branches and actual Git/Godot evidence, with graphical and physical-phone checks separate from headless checks. The project is configured for Godot 4.7; existing GitHub Actions use 4.5.1. Record actual versions and verify compatibility, never silently assume parity. Current reviewed repository reference: main at 767ca4b156b350425f55da7e245885f7493ecd90 (not locally verified). Use the current repo state and docs/PRESENTATION_ROADMAP.md as the source of truth; do not redo merged PRs #51–53. Do not mark a task complete without user approval. No direct main pushes or automatic merge. The ADC v1.7 Docker runner cannot handle this nested project yet: use the existing CI or explicit game/ path tests until subdirectory support is added. Do not reorganize the repository to work around this.

## Tasks (priority 1 = highest)

### M01 — Verify mobile baseline
Priority: 10 | Requires: none
Objective: Inspect main and existing CI; establish a clean reference for the 12-room campaign, menu, wardrobe and puzzle tests. Resolve version/test blockers before feature work.
Acceptance: Record exact commit, actual Godot version, import log and all_rooms_smoke plus existing puzzle suite results. Distinguish the prior successful PR run from the new baseline. Record outstanding graphical/device checks. No feature changes required.

### M02 — Finish living cosmetic motion
Priority: 20 | Requires: M01
Objective: Audit merged living painted cosmetics before adding variants: wing root anchoring, hook-head alignment, spell launch/flight/hit/miss, petal and dust behavior, wardrobe try-on. Fix only reproduced issues.
Acceptance: Run relevant animation, player, wardrobe and rendering tests; add focused regressions for degenerate fading geometry and any reproduced issue. Preview owned/unowned items, cancel restores appearance, equip persists owned item only. No physics, reward or timing changes. Capture real visuals; get user review.

### M03 — Polish biome-specific lifts and props
Priority: 30 | Requires: M02
Objective: Review existing merged gothic lifts and throwing cog. Finish genuine painted side-view art where missing, with readable collision silhouettes and restrained audio/visual feedback. Do not redo accepted art.
Acceptance: Check lift paths, docking, collision, clockwork receiver behavior, cog mass and trajectory against baseline. Real gameplay captures show matching art and collisions. Existing room solutions pass.

### M04 — Mobile touch and performance gate
Priority: 40 | Requires: M03
Objective: Verify landscape touch, multi-touch, aim, pause/resume, safe areas, restart and UI readability. Profile representative rooms and cosmetic effects on a real Android device when available.
Acceptance: Proposed target: stable 60 fps on the chosen reference phone, or documented 30 fps low-end target. Record device/model, frame times, memory, load time and control findings. No stuck controls, cropped HUD or save loss; desktop tests alone do not satisfy device acceptance.

### M05 — Prototype one new biome mechanic
Priority: 50 | Requires: M04
Objective: Create one small optional or development-only Sunken Ziggurat puzzle, using the proposed stone weight relay OR rotating light mechanic. Teach it safely before mixing with existing verbs. No full biome expansion yet.
Acceptance: One editor-editable scene with distinct carved-stone visuals and a reproducible intended solution; reset/retry works; add a physics-driven solve test; existing campaign IDs and saves unchanged until approved. Human approves the mechanic before adding rooms.

### M06 — Validate rewards and persistence
Priority: 60 | Requires: M05
Objective: Audit earned Memory Chests, watch keys, pity, Thread, owned cosmetics, daily challenge and stopwatch records. Improve only demonstrated gaps; keep billing out of scope.
Acceptance: Deterministic tests cover rarity/pity boundaries, duplicate handling, save/reload and try-on ownership. No paid random rolls or advantages, no fabricated rankings; offline/unavailable service behavior is honest. Record any unimplemented design features rather than claiming success.

### M07 — Prepare small mobile playable release
Priority: 70 | Requires: M06
Objective: Package the polished campaign and approved optional additions for a supervised Android playtest. Update README, known limitations and repeatable test instructions.
Acceptance: Clean-checkout CI and chosen Godot version pass; actual Android install/launch and representative puzzle completion verified; pause/resume and saves checked. Record artifacts, commit, test logs and visual signoff. No public release or merge without approval.

## Session prompt
Continue the highest-priority eligible Ghost Girl Mobile task only. Inspect the current repository and relevant approved knowledge. Establish the baseline, make the smallest useful reversible improvement, run relevant actual tests, and record commit, engine version, commands, results, unresolved blockers and visual/device review requirements. Preserve existing puzzle solutions, saves and approved art. End with the controller status marker; request approval before moving to the next task.

## Evidence and setup
- Keep separate mobile project memory; use Git commits, test logs and human ratings as evidence.
- Existing successful PR #53 run: https://github.com/sinnes7kx/GhostGirl-Mobile/actions/runs/47940195257 (head 8382b526; not the main merge commit).
- Existing workflow uses Godot 4.5.1; project declares 4.7. Use explicit version and investigate compatibility.
- ADC v1.7 expects project.godot at Git root; the mobile repo has game/project.godot. Use repository CI or manual tests until nested project support is added.
- Do not use any previous desktop Ghost Girl animation/combat task template.
- Never equate headless success with visual or Android device approval.
- No changes were made to GitHub.

Sources:
- https://github.com/sinnes7kx/GhostGirl-Mobile/blob/main/docs/GAME_DESIGN.md
- https://github.com/sinnes7kx/GhostGirl-Mobile/blob/main/docs/PRESENTATION_ROADMAP.md
- https://github.com/sinnes7kx/GhostGirl-Mobile/blob/main/.github/workflows/godot-validation.yml
- https://github.com/sinnes7kx/GhostGirl-Mobile/blob/main/game/project.godot
