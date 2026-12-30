# Ghost Girl Mobile — Project Development Instructions

These instructions apply to the entire repository. Treat this repository as one continuous, existing Godot game. Extend and improve it in place; do not create a separate game or standalone project for each level or feature.

## Project continuity and architecture

- Before making changes, inspect the existing `project.godot`, scenes, scripts, resources, level flow, save/progression systems, input handling, and current project conventions.
- Work inside this repository and its established architecture. Do not create another Godot project, another `project.godot`, or a parallel copy of the game unless explicitly requested.
- Add new levels as scenes/resources within the existing level structure and integrate them into the actual progression, chapter, level-selection, and transition systems.
- Reuse and extend existing player abilities, puzzle mechanics, UI, audio, shaders, environmental systems, and resources. Prefer reusable systems over one-off scripts.
- Preserve existing levels, player progress, save data, and working mechanics. Do not silently replace or remove content.
- If the intended level structure or integration point is unclear, inspect further and document the uncertainty before making architectural changes.

## Level design: challenging, thoughtful, and mechanic-driven

The game must become more interesting and intellectually satisfying as it progresses. New levels should not be filler, simple obstacle courses, or long walks from one end of a room to the other.

- Make levels meaningfully challenging. Require observation, planning, experimentation, spatial reasoning, and clever use of the game's puzzle mechanics.
- Build puzzles around interacting mechanics, not merely repeating one mechanic several times. Combine abilities and environmental elements in ways that create satisfying discoveries.
- Make the player understand the rules through visual and audio feedback, then ask them to apply those rules in increasingly creative ways.
- Prefer multi-step puzzles with clear cause-and-effect relationships, meaningful choices, and satisfying solutions. Introduce complexity progressively rather than relying on arbitrary difficulty.
- Encourage players to think about order, timing where appropriate, positioning, momentum, reach, height, object placement, and how one mechanism affects another.
- Avoid solutions that depend on pixel-perfect execution, unexplained hidden rules, tedious repetition, or guessing what the designer intended.
- Provide enough clues, framing, and feedback that a clever player can reason out the solution without being given the answer.
- Test puzzles for softlocks, sequence breaks, accidental bypasses, unclear feedback, and cases where the intended solution is not actually possible.

## Vertical level structure: stacked floors

Use vertical space as a defining part of level design. Prefer compact, layered spaces over long horizontal levels.

- As a general target, design substantial levels around **two or three vertically stacked floors** connected by deliberate routes such as stairs, lifts, ladders, shafts, platforms, portals, or other established traversal mechanics.
- Make the floors interact. A switch, movable object, mechanism, or action on one floor should often change the situation on another floor.
- Use openings, balconies, windows, grates, lifts, shafts, and sightlines to help players understand how the floors relate spatially.
- Give each floor a distinct gameplay purpose, puzzle role, or environmental identity. Avoid making multiple floors feel like repeated copies.
- Design meaningful vertical routes and shortcuts. Let players look down or up and plan how to move objects, activate mechanisms, or reach a destination across levels.
- Keep the overall footprint reasonably compact. Do not stretch a level into a long horizontal corridor simply to increase playtime.
- Use two or three floors as the preferred pattern, not a rigid rule for every small room. A short introductory room, transition space, or intentionally special set-piece may use a different layout when that is better for gameplay.
- Ensure the camera, player readability, collision, navigation, and controls remain clear when floors overlap or connect. Communicate which surfaces are walkable and which are background.
- Make verticality support the puzzle design; stacked floors should not be decorative layers with no gameplay relationship.

## Cosmetic generation and customization rules

Cosmetic design must respect the type and material of each item. Do not apply the generic **Pattern** option to every cosmetic category.

- **Dresses are the only cosmetic category that should use the Pattern option** as a normal design/customization control.
- For all non-dress cosmetics—including hooks, spells, halos, wings, accessories, effects, and other wearable or collectible categories—do not use, generate, or expose the Pattern option.
- Design non-dress cosmetics through category-appropriate visual properties instead: silhouette, shape, material, colour palette, ornamentation, glow, particles, animation, trim, gems, engraving, or other details that suit the item.
- Do not simulate a pattern selector under another name for non-dress items. A cosmetic may have detailed surface decoration, but it should be authored as part of that item's design rather than offered as a generic pattern customization option.
- When editing the cosmetic system, inspect the existing category definitions, data model, UI controls, generators, and saved customization data. Apply the restriction consistently in both the interface and the underlying generation/validation logic.
- Preserve existing saved cosmetics and avoid breaking old save data. If existing non-dress cosmetics contain pattern values, handle them safely and migrate or ignore them without data loss.
- Verify that dresses still retain their Pattern option and that every non-dress category no longer offers or generates it.

## Puzzle quality checklist

Before considering a level complete, verify that:

1. The central puzzle asks the player to think, not just move through a space.
2. At least one mechanic is used in a clever or unexpected but understandable way.
3. Where suitable, mechanics or objects on different floors affect one another.
4. The intended solution is fair, discoverable, and consistently achievable.
5. The level has no unintended softlocks or progression blockers.
6. The layout is compact and uses vertical space purposefully rather than becoming a long horizontal stretch.
7. The challenge fits the player's current abilities and builds on previously taught concepts.
8. The level is enjoyable to replay and has clear feedback for important actions.

## Visual and gameplay consistency

- Follow the established Ghost Girl art direction, palette, atmosphere, UI language, and animation conventions already present in the project.
- Preserve the existing character design and established mechanics unless a change is explicitly requested.
- Make floors, foreground/background layers, interactive objects, hazards, and puzzle states visually distinguishable.
- Use sound, animation, lighting, and visual effects to communicate state changes and puzzle feedback without overwhelming the player.
- Keep controls responsive and interactions predictable.

## Development and verification workflow

For every level or substantial feature:

1. Inspect the current implementation and identify the correct integration points.
2. Briefly plan the puzzle, floor layout, mechanic interactions, and progression connection.
3. Implement within the existing project structure.
4. Run the project using the repository's configured Godot version and available checks.
5. Test the actual player route and puzzle solution, including transitions and failure/retry cases.
6. Check that existing levels and shared systems still work.
7. Record changed files, tests performed, known limitations, and follow-up work in the project's established journal or documentation.

Do not claim a level is integrated or tested unless it has actually been integrated and tested. If runtime testing is unavailable, state that clearly and provide the checks that were completed.

## Priority

The goal is to build one cohesive, increasingly polished puzzle game. Prioritize clever, demanding, fair puzzles and compact two-to-three-floor level layouts with meaningful cross-floor interactions over simply producing more rooms or more content.
