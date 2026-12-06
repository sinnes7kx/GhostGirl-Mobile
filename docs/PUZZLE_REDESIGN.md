# Puzzle redesign — beyond simple crossings

The first wing should teach a mechanic in a safe situation, then require a second application in a new context. Later rooms should rely on at least two interacting mechanisms, meaningful state changes and independent routes across three or more floors where the architecture supports them. Difficulty comes from understanding dependencies, not mobile precision or timers. Preserve the painted aesthetic; no unsupported floating masonry. Keep hidden watches optional and recoverable. A reset must restore usable routes without removing earned cosmetics or watches. Default hints are now off; optional hints should eventually be progressive (observation, suggestion, explicit solution).

## Proposed room-by-room changes (design, not yet implemented)
1. The Weighed Door — keep the first crate tutorial but add an overhead service gallery and second plate that holds a gate while a different object is moved below; require using the same crate twice.
2. Lantern Bride — split the chapel into an upper bridal gallery and dark crypt. Carry light to reveal a route, send lantern down a chute, then retrieve and use it to light a different receiver. No blind mandatory jumping.
3. Checkerboard Sacristy — heavy stone can select which floor section collapses. Use a removable counterweight to set the lower route before releasing the upper bridge. Add an accessible reset lever.
4. Second Hand — movable gear powers the clock. Ride to an upper gallery, retrieve the gear through a hook opening, stop the hand at a useful position, and use the stationary hand as part of a return route.
5. Moon-lock Conservatory — three floors with an interconnected moonlight circuit. Rotate or carry a prism to route light to the lift, then redirect the same beam to expose an anchor and a gate.
6. The Long Chain — finale of first wing. Route across lower, middle and upper floors; use a weight circuit and adjustable anchor to cross back through a transformed chamber. A small optional watch route rewards comprehension.
7. The Falling Weight — three floors with two receivers and a movable chute; a single object must be routed to activate the correct lift at the correct stage.
8. The Wandering Anchor — three or four floors with two independently selectable docking positions, moon seals and a second movable anchor; players must move an anchor from another floor before their return route exists.

## Acceptance criteria before art lock
- The solution has a meaningful intermediate state and cannot be bypassed by a long jump or one obvious throw.
- All mandatory actions are discoverable from architecture, visible mechanisms, sound and light.
- All failure modes have a recoverable state or a clearly accessible reset.
- Each room is tested with actual player controls, including missed throws, falling, re-entry and replay.
- Add final paintings, collision-registered floors and masks only after playable geometry is validated; art, moving objects, foreground layers and architecture stay separate.

## Design rules (approved)
- Campaign puzzles have no expiring reveals, countdown gates, disappearing required routes, or time-limited solutions. Moving mechanisms must wait at docks and have a recall/retry route. Movement animations and settling checks are presentation/physics, not puzzle deadlines.
- Increase difficulty through dependencies, spatial reasoning, reuse of objects, and alternative configurations, not tighter input windows. Every mandatory state must be recoverable or resettable.
- Daily challenges are separate optional speedruns. A timer only ranks successful completions; it never affects puzzle logic. UTC defines the global daily seed. Use a deterministic solvable generator and a server-side leaderboard; do not claim client-reported movement is cheat-proof.
