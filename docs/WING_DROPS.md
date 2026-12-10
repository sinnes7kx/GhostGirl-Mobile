# Secret and prestige cosmetic rewards

The random clear-drop rules in PR #80 are superseded by the owner's 2026-12-10 instruction. Normal completion, replay completion and ghost race completion no longer roll wings.

| Achievement | Reward |
| --- | --- |
| Discover the first distinct hidden campaign pocket watch | Pale Moth Wings (Pearl) |
| Discover six distinct hidden campaign pocket watches | Nocturne Wings (Dusk) |
| Earn Rose Gold stopwatches in three different campaign rooms | Rose Gold Laureate hook |
| Collect all twelve hidden campaign pocket watches | Keeper of Hours (existing reward) |

Initial milestone thresholds are editable constants in autoload/cosmetics.gd. Wings are excluded from the ordinary Memory Chest roll pool, but can still be previewed; existing crafting of unlocked wing palettes remains available. The prestige hook is a dedicated rose-gold tint and chain using the existing Moonclasp painting, not a newly painted silhouette. It is not random, craftable or purchasable. Trophies count only qualified secret-route records, not ordinary fast clears. Repeating the same secret or trophy does not grant another reward. Existing owned/equipped wings, including old campaign_drop instances, are preserved. Previously collected watches and Rose Gold records qualify automatically on load. No new save schema or server calls.

New secret rewards are awarded after the watch file is saved, with a brief wordless artwork reveal. A newly earned prestige reward can show its reveal after recorded race timing is finalized. Normal campaign advancement remains automatic. Missing art does not revoke earned ownership.

## Evidence

Godot 4.5.1 actual local engine: clean import and 17/17 milestone checks passed, including distinct secrets, prestige eligibility, legacy ownership, reload/equip, and actual wearable textures. The exact committed cosmetics, hidden_watch and milestone-test source hashes were verified against the earlier local archive with the new files applied. This is not a full latest-main checkout. Fresh CI and a new end-to-end secret/reward reveal review remain required.
