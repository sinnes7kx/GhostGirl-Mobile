# Wing I — Room 4: Second Hand / Twin Circuit

Two simultaneous pressure contacts power the clock. Place the gear on the cargo-only plate at (400,600), then stand on the living plate at (620,600) for 0.65 seconds. Either settled placement or a throw is valid. Partial charge resets on lost contact; full charge remains for the attempt. The gear remains reusable. Jump onto the hand and ride across. If a fall returns you to spawn, cast moonlight toward the near-bank receiver from around x=550 to recall the hand and retry. There is no deadline.

## Secret solution (developer spoilers)
After charging and riding the hand, approach the original hidden watch at (1330,560). It reveals within 150 units and collects within 45 units of the player centre. Previously collected watches still qualify the current attempt when revisited. A genuine ride is required for exit. Restart resets the mechanism, not saved watches or trophies. Old and new route times are not directly comparable.

## Implementation and evidence
The previous local patch passed 29/29 Level 4 gameplay checks, 32/32 graphical checks and 229/229 total headless checks in Godot 4.5.1 on the earlier playtest archive. Its first fresh editor import crashed at shutdown; a second import and gameplay run passed. This main-targeted adaptation preserves current scene UIDs and newer real-contact gear sound logic, and retains the controlled contact regression alongside the new input-driven puzzle fixture. The contact fixture is moved away from the plates. These adapted files require fresh CI; the local results do not establish that the revised branch passes. No shared physics, rewards, assets, save schemas, or servers are changed. No additional artwork upload required.

Run from the Godot root: godot --headless --path . --fixed-fps 60 res://tests/second_hand_test.tscn
