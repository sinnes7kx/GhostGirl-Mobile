# Daily Moon Circuit
Open from the pause menu. The daily chamber has two floors, eight numbered moon relays, a recallable lift and a locked exit. Cast at relays to toggle the three indicated lights. All eight must be lit simultaneously. No countdown, disappearing anchor or limited move count in the puzzle itself. A replay resets the circuit; practice is available without a connection.

Version 1 uses UTC YYYYMMDD and an integer deterministic generator shared by Godot and Python. It varies relay connectivity, starting state and station positions. The scramble consists of four distinct reversible moves in an invertible eight-relay ring; a solution always exists. This is a first procedural puzzle family, not a fully random painted world generator.

## Online service
The API and persistent SQLite leaderboard are implemented but not deployed. Local development:
```
python server/daily.py
```
Set game/project.godot daily/leaderboard_url to http://127.0.0.1:8080 for desktop local development or your deployed HTTPS URL for phones. Enable Android INTERNET permission when exporting. Production: run server/Dockerfile behind a TLS reverse proxy, mount persistent /data, add backups, request limits, monitoring and display-name moderation. Do not expose the development server directly to the internet. No credentials in the repository.

GET /v1/daily returns server UTC date, version, seed, puzzle and top 20. POST /v1/start creates a random run token and records server start time. POST /v1/finish validates the token and replays relay moves, then stores each pseudonymous installation's fastest daily time. The client shows the top five. Server time includes pauses and network travel. Offline runs never enter the ranked board. A run can finish after midnight on its original board within 48 hours; this is a submission retention limit, not a puzzle deadline.

## Integrity limits
The server verifies the circuit solution and elapsed wall-clock time, not character motion or client integrity. A modified client can submit a solved sequence without walking, and install identity is not a verified account. This is a provisional leaderboard for testing, not competitive anti-cheat. Before public competitive rollout, add authoritative replay/input validation and abuse controls. The service is opt-in via endpoint configuration; no data is sent when unconfigured. Player key, display name, relay moves and time are the only submitted gameplay data.
