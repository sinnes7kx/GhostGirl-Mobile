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
