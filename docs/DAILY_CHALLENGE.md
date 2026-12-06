# Daily Moon Circuit
Open from the pause menu. The daily chamber has three physical floors, eight to eleven numbered moon relays, two recallable lifts and a locked exit. Cast at relays to toggle the three indicated lights. All active relays must be lit simultaneously. Discovery uses only the first two floors. No countdown, disappearing anchor or limited move count in the puzzle itself. A replay resets the circuit; practice is available without a connection.

Version 2 uses UTC YYYYMMDD and an integer deterministic generator shared by Godot and Python. The date selects Discovery (8 relays, 4 minimum casts), Enigma (10 relays, 5 minimum casts) or Mastery (11 relays, 6 minimum casts). Relay positions, connectivity and starting state vary. The reversible neighbor-toggle cycle is invertible when its length is not divisible by three, so the advertised minimum is exact; every generated puzzle is solvable. The upper floor is enabled for Enigma and Mastery. This is a procedural puzzle family, not a fully random painted world generator. Version 2 uses separate SQLite tables so existing v1 records are not overwritten or mixed with incompatible scores. Client and server must both use v2.

## Online service
The API and persistent SQLite leaderboard are implemented but not deployed. Local development:
```
python server/daily.py
```
Set game/project.godot daily/leaderboard_url to http://127.0.0.1:8080 for desktop local development or your deployed HTTPS URL for phones. Enable Android INTERNET permission when exporting. Production: run server/Dockerfile behind a TLS reverse proxy, mount persistent /data, add backups, request limits, monitoring and display-name moderation. Do not expose the development server directly to the internet. No credentials in the repository.

GET /v1/daily returns server UTC date, version, seed, puzzle and top 20. POST /v1/start creates a random run token and records server start time. POST /v1/finish validates the token and replays relay moves, then stores each pseudonymous installation's fastest daily time. The client shows the top five. Server time includes pauses and network travel. Offline runs never enter the ranked board. A run can finish after midnight on its original board within 48 hours; this is a submission retention limit, not a puzzle deadline.

## Integrity limits
The server verifies the circuit solution and elapsed wall-clock time, not character motion or client integrity. A modified client can submit a solved sequence without walking, and install identity is not a verified account. This is a provisional leaderboard for testing, not competitive anti-cheat. Before public competitive rollout, add authoritative replay/input validation and abuse controls. The service is opt-in via endpoint configuration; no data is sent when unconfigured. Player key, display name, relay moves and time are the only submitted gameplay data.

## Validation
Cross-language fixtures for all three tiers, 730 actual calendar-date solutions, SQLite ranking/replay tests, a real localhost HTTP start/finish/board round-trip, and a Godot Mastery traversal using ordinary player inputs from spawn to exit are included. Public hosting and authoritative movement verification remain outstanding.

Daily lifts use explicit spell-controlled departures: crossing or standing on a dock does not start travel. Cast beside a landing to recall its deck or while aboard to travel. Campaign lifts retain their existing behavior. The full-input Mastery fixture checks valid casting positions and verifies that the first dock crossing does not change floors.

The entrance elevator deck is flush with the ground floor in a shallow recessed dock, rather than forming an eight-unit step. A solid catch floor below the deck prevents falls into an empty shaft; a normal jump can leave that recess. The traversal fixture explicitly verifies that the player reaches the far side of the dock on foot.
