# Community echoes — online replay discovery (phase 2)

Depends on PR #76 (local ghost races). This is an unranked public replay board, not live multiplayer or a verified leaderboard.

## Play

Complete a campaign room to save a local recording. From Best Times > My Personal Bests > Race ghost, select a room. Choose an echo and Race selected to download its data and launch the actual room. Open replay file remains available when the service is offline. Share my best publishes only after explicit confirmation; cancel leaves it local. Names are generated anonymous aliases, not accounts. Remove my shared runs deletes the installation's published recordings from the service; it cannot recall copies already downloaded. Sharing replaces that installation's previous share of the same room and expires from discovery/download after 30 days. Expired records are purged on subsequent service requests. The private removal key is saved locally in user://ghost_board_owner.cfg; keep it private, and retain it if reinstalling. The server stores its SHA-256 hash, not the key itself. Ordinary local play and local records are unchanged.

## Configure and deploy

For a private local development test, from the repository root on Linux/macOS:
```sh
GHOST_BOARD_ENABLED=1 DAILY_DB=./community-test.sqlite3 python3 server/daily.py
```
For PowerShell:
```powershell
$env:GHOST_BOARD_ENABLED = "1"
$env:DAILY_DB = "community-test.sqlite3"
python server/daily.py
```
Set the Godot project setting daily/leaderboard_url to http://127.0.0.1:8080 for the local test only. The existing daily endpoints remain available. The Dockerfile includes ghosts.py; for real devices, configure the existing service behind HTTPS, persistent SQLite storage, reverse-proxy rate/concurrency/body limits and monitoring. Keep GHOST_BOARD_ENABLED unset (disabled) until hosting protections and privacy/retention policies are approved. Do not expose the Python development HTTP server directly to the internet. This MVP does not provide abuse moderation, account authentication, production backup/deletion procedures, or service-level load testing. HTTP/proxy logs may include IP addresses; disclose and limit their retention separately. The service caps request bodies at 4 MiB, replays at 15 minutes, storage at 120 active recordings, and responses at 30 entries per room. These are pilot limits, not a production scale design. The compatibility identifier must be bumped on incompatible changes; older local v1 tapes do not contain a geometry fingerprint, so use recordings from the same compatible build.

## Verification

Godot 4.5.1 actual local engine: community picker fixture 8/8 (synthetic response validation), real localhost HTTP integration 12/12 (actual publish confirmation, cancel, listing, removal, republish, menu-to-room launch and downloaded opponent). Python unittest discovery 8/8 (4 daily regressions and 4 community tests, including actual HTTP round trip, validation, expiry, consent, capacity and removal isolation). All tested new client, server and fixture source blobs plus main_menu.gd match the committed versions. The local base was the earlier project archive with PR #76 applied, not an entire fresh checkout of the latest branch. CI includes both new Godot fixtures; fresh branch CI, graphical/mobile review, full race completion, production deployment and load testing remain pending. No new binary assets.

The real HTTP fixture uses an isolated disposable SQLite DB, localhost only, and disposable XDG user data. Never run it against a public service. The test publishes a short synthetic valid tape, then confirms that an actual Godot room and race controller receive it; it does not simulate two real users completing races.

## Main integration and local pilot follow-up

PR #77 was merged into the earlier feature branch, but its changes were not present in main at eaad7b599ebb4de491ae83a9c8d9c1d25562fe81. This main-targeted follow-up restores all twelve changed files from #77 with matching original blob hashes before the additional CI/documentation edits.

On Windows, with Python 3 installed, open PowerShell in the repository and run:

    .\tools\start_community_pilot.ps1

The script runs in the foreground on 127.0.0.1:8080, creates a persistent ignored .local/community.sqlite3 database, and enables opt-in replay sharing for this local process. Stop with Ctrl+C. If your PowerShell policy disallows scripts, use the manual commands above rather than weakening system policy. Alternatively, with Docker Compose installed:

    docker compose -f server/compose.pilot.yml up --build

The Compose pilot binds only to localhost, includes a health check, and retains data in a named volume. Stop with Ctrl+C or docker compose -f server/compose.pilot.yml down; do not delete the volume unless intentionally removing test data. These are alternative launch methods, not simultaneous services. In Godot, configure daily/leaderboard_url to http://127.0.0.1:8080. Open Best Times > Race ghost. This runs on your PC only; players on other computers cannot connect until a suitably secured host is configured.

Follow-up testing: Python server 8/8; Godot community picker 8/8; actual localhost HTTP integration 12/12; new full race fixture 18/18. The latter uses ordinary walking, hook, throw, swing and jump inputs to complete The Weighed Door twice, records the first completed run, races it, checks the real finish result and clear count, restarts through the rematch signal, and verifies that leaving clears the opponent. No teleportation or forced solve. The new fixture and recovered tested community source hashes match the committed versions. The Godot tests ran in the earlier local archive with the replay and community implementation, not a full fresh checkout of latest main. The new launchers are provided for review; Windows PowerShell and Docker execution were not available locally. No public hosting, real remote players, verified ranking, graphical review or production load testing has been completed.
