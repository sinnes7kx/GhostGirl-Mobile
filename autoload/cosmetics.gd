extends Node
## The Wardrobe of Memories: cosmetic catalog, earned rolls, pity, Thread and the local save.
## Cosmetics are visual only. Nothing here may ever touch gameplay values.
## Rolls are earned in play and never sold (see docs/GAME_DESIGN.md §6 and §6b).

signal collection_changed
signal equipped_changed(slot: String)

enum Tier { FADED, LACE, ROSE, MOONLIT, ETERNAL }

const TIER_NAMES := ["Faded", "Lace", "Rose", "Moonlit", "Eternal"]
## Per-roll base odds in percent. Shown to the player as-is before every roll.
const TIER_ODDS := [52.0, 28.0, 13.0, 5.5, 1.5]
const TIER_COLORS := [Color("8d8794"), Color("efe9df"), Color("e0466e"), Color("b9adf0"), Color("e3c47e")]
const PITY_ROSE := 10      ## a Rose-or-better roll is guaranteed within this many rolls
const PITY_MOONLIT := 40   ## a Moonlit-or-better roll is guaranteed within this many rolls
const SHIMMER_CHANCE := 1.0 / 40.0
const WEARS := ["Pristine", "Mended", "Moth-kissed", "Tear-stained"]
const WEAR_ODDS := [40.0, 30.0, 20.0, 10.0]
const THREAD_PER_DUPLICATE := [1, 2, 4, 10, 25]
const THREAD_COST := [5, 10, 25, 80, 200]
const SAVE_PATH := "user://wardrobe.json"
const WATCH_SAVE_PATH := "user://clockwork_watches.cfg"
const SECRET_HOOK := "hook_keeper_of_hours"
# Actual persistent collectible IDs, not room file names or timed trophies.
const SECRET_WATCH_IDS := ["weighed_door","lantern_bride","checkerboard_sacristy","second_hand","moon_lock_conservatory","the_long_chain","falling_weight","wandering_anchor","hall_of_reflections","moonwoven_passage","borrowed_light","ancient_reliquary"]

## Catalog. `tints` are palette variants; the first is the common one, later ones are rarer.
## `sku` is the platform product id when the store sells this exact item (fixed tint, Pristine).
const CATALOG := [
	{"id": "dress_mourning", "name": "Ash-grey Mourning Dress", "slot": "dress", "tier": Tier.FADED,
		"tints": [["Ash", "c9c4cf"], ["Soot", "8f8a96"], ["Bone", "efe6d6"]], "sku": ""},
	{"id": "ribbon_bone_lace", "name": "Bone-lace Collar Ribbon", "slot": "headpiece", "tier": Tier.LACE,
		"tints": [["Bone", "efe9df"], ["Lilac", "d6c8f0"], ["Ink", "4a4452"]], "sku": ""},
	{"id": "dress_moth_wing", "name": "Moth-wing Dress", "slot": "dress", "tier": Tier.LACE,
		"tints": [["Dusk", "cbb8d8"], ["Dust", "d8ccb4"], ["Night", "8a7aa8"]], "sku": "gg_dress_moth_wing"},
	{"id": "hook_bleeding_heart", "name": "Bleeding-Heart Rose Hook", "slot": "hook", "tier": Tier.ROSE,
		"tints": [["Crimson", "e0466e"], ["Wine", "8e1f3a"], ["Blush", "f3a7c0"]], "sku": "gg_hook_bleeding_heart"},
	{"id": "veil_black_lace", "name": "Black Lace Veil", "slot": "headpiece", "tier": Tier.ROSE,
		"tints": [["Jet", "2b2630"], ["Plum", "5a3a5e"], ["Silver", "c8c4d8"]], "sku": ""},
	{"id": "glow_lunar_requiem", "name": "Lunar Requiem Spell-glow", "slot": "spell_glow", "tier": Tier.MOONLIT,
		"tints": [["Silver", "e6e0ff"], ["Violet", "a99be0"], ["Eclipse", "ff9a6a"]], "sku": ""},
	{"id": "dress_stained_glass", "name": "Stained-glass Dress", "slot": "dress", "tier": Tier.MOONLIT,
		"tints": [["Cathedral", "b9adf0"], ["Rose window", "f08aa5"], ["Emerald", "8fd0b0"]], "sku": ""},
	{"id": "hook_keeper_of_hours", "name": "Keeper of Hours", "slot": "hook", "tier": Tier.ETERNAL, "living": "clockwork", "light": "ffdc96",
		"chain": {"name": "Gold and moonstone", "motion": 1, "deep": "2e1a10", "metal": "c98f36", "polish": "ffe7ac", "light": "cfc4ff"},
		"strike": {"style": "dial", "light": "f2bd5e", "polish": "e9e2ff"},
		"tints": [["Moonstone and antique gold", "e4d8c6"]], "sku": "", "secret": true},
	{"id": "companion_midnight_watch", "name": "Midnight Watch Companion", "slot": "companion", "tier": Tier.ETERNAL,
		"tints": [["Brass", "e3c47e"], ["Silver", "dcdce8"], ["Blackened", "4a4040"]], "sku": ""},
	{"id": "dress_moonlace", "name": "Moonlace Dress", "slot": "dress", "tier": Tier.LACE,
		"tints": [["Moon-blue","a8b8eb"],["Silver","e6e2f0"],["Lavender","c2a9df"]], "sku": ""},
	{"id": "dress_rose_mourning", "name": "Rosemourning Dress", "slot": "dress", "tier": Tier.ROSE,
		"tints": [["Wine","8e536d"],["Lilac","c5a5d6"],["Ink","656173"]], "sku": ""},
	# Dresses with a shape of their own: `outfit` names their sheets in art/player/girl/.
	{"id": "dress_patchwork", "name": "Puppeteer's Patchwork", "slot": "dress", "tier": Tier.ROSE, "outfit": "patchwork",
		"tints": [["Original","ffffff"],["Moonlit","b9b4f0"],["Faded","d9c8b4"]], "sku": ""},
	{"id": "dress_gothic", "name": "Black Rose Gown", "slot": "dress", "tier": Tier.MOONLIT, "outfit": "gothic", "reward_only": true, "shortcut": true, "requirement": "Leave a room without doing what it asks.",
		"tints": [["Black rose","ffffff"],["Nightshade","a48cf0"],["Deep sea","7ab4d8"]], "sku": ""},
	{"id": "dress_bridal", "name": "Lantern Bride's Gown", "slot": "dress", "tier": Tier.MOONLIT, "outfit": "bridal", "reward_only": true, "solve_room": "lantern_bride", "requirement": "Light both candles in Lantern Bride.",
		"tints": [["Ivory lace","ffffff"],["Moonlit","c9c6f5"],["Blush","f6cfd6"]], "sku": ""},
	{"id": "dress_bloody", "name": "Bloodied Bridal Gown", "slot": "dress", "tier": Tier.MOONLIT, "outfit": "bloody",
		"tints": [["Ivory and blood","ffffff"],["Moonlit","c9c6f5"],["Dried rose","e3bdb8"]], "sku": ""},
	{"id": "hair_pigtails", "name": "Ribbon Pigtails", "slot": "hairstyle", "tier": Tier.FADED, "hair": "pigtails",
		"tints": [["Red ribbons","ffffff"]], "sku": ""},
	{"id": "hair_bob", "name": "Porcelain Bob", "slot": "hairstyle", "tier": Tier.FADED, "hair": "bob",
		"tints": [["Moon silver","ffffff"]], "sku": ""},
	{"id": "hair_braid", "name": "Long Moonlit Braid", "slot": "hairstyle", "tier": Tier.ROSE, "hair": "braid",
		"tints": [["Moon silver","ffffff"]], "sku": ""},
	{"id": "hair_curls", "name": "Midnight Ringlets", "slot": "hairstyle", "tier": Tier.ROSE, "hair": "curls",
		"tints": [["Moon silver","ffffff"]], "sku": ""},
	{"id": "hair_bun", "name": "Princess Bun", "slot": "hairstyle", "tier": Tier.MOONLIT, "hair": "bun",
		"tints": [["Moon silver","ffffff"]], "sku": ""},
	# Made for Ghost Diva from a model; only the layer it changes. Her skin at the neckline is in it, so it has one tint.
	{"id": "dress_black_lace", "name": "Black Lace Gown", "slot": "dress", "tier": Tier.ROSE, "outfit": "black_lace",
		"tints": [["Black lace","ffffff"]], "sku": ""},
	{"id": "shoes_violet_stripes", "name": "Violet Striped Stockings", "slot": "shoes", "tier": Tier.LACE, "shoes": "violet_stripes",
		"tints": [["Violet","ffffff"]], "sku": ""},
	{"id": "shoes_prism_stripes", "name": "Prism Striped Stockings", "slot": "shoes", "tier": Tier.ROSE, "shoes": "prism_stripes",
		"tints": [["Rainbow","ffffff"]], "sku": ""},
	{"id": "shoes_rose_lace_boots", "name": "Rose Lace Boots", "slot": "shoes", "tier": Tier.ROSE, "shoes": "rose_lace_boots",
		"tints": [["Crimson and lace","ffffff"]], "sku": ""},
	# Shoes are drawn only for standing and walking so far: `preview_only` keeps them to the Wardrobe's
	# mirror, never rolled or worn in play, until art/player/girl/shoes/ covers every sheet.
	{"id": "shoes_ivory", "name": "Ivory Ribbon Shoes", "slot": "shoes", "tier": Tier.LACE, "shoes": "ivory", "preview_only": true,
		"tints": [["Ivory","ffffff"]], "sku": ""},
	{"id": "shoes_patch", "name": "Patchwork Shoes", "slot": "shoes", "tier": Tier.LACE, "shoes": "patch", "preview_only": true,
		"tints": [["Wine and blue","ffffff"]], "sku": ""},
	{"id": "shoes_rose", "name": "Black Rose Shoes", "slot": "shoes", "tier": Tier.ROSE, "shoes": "rose", "preview_only": true,
		"tints": [["Black and rose","ffffff"]], "sku": ""},
	{"id": "shoes_glass", "name": "Glass Slippers", "slot": "shoes", "tier": Tier.MOONLIT, "shoes": "glass", "preview_only": true,
		"tints": [["Moon glass","ffffff"]], "sku": ""},
	{"id": "hook_silver_thorn", "name": "Silver Thorn Hook", "slot": "hook", "tier": Tier.LACE,
		"tints": [["Silver","d9dfea"],["Moon-blue","b0c6ed"],["Lavender","c6b0ec"]], "sku": ""},
	{"id": "hook_moonclasp", "name": "Moonclasp Hook", "slot": "hook", "tier": Tier.ROSE,
		"tints": [["Pearl","e4e0ff"],["Wine","bb789d"],["Dusk","b3a5db"]], "sku": ""},
	{"id": "glow_rose_spark", "name": "Rose Spark", "slot": "spell_glow", "tier": Tier.FADED,
		"tints": [["Rose","f0b2d8"],["Wine","ca82b0"],["Pearl","eedbff"]], "sku": ""},
	{"id": "glow_pale_wisp", "name": "Pale Wisp", "slot": "spell_glow", "tier": Tier.ROSE,
		"tints": [["Frost","b1dcf4"],["Silver","e1e8ff"],["Lilac","c4b8ff"]], "sku": ""},
	{"id": "halo_thorn", "name": "Thorn Halo", "slot": "headpiece", "tier": Tier.LACE,
		"tints": [["Antique silver","d0c7d9"],["Rose","e1a3c4"],["Moon-blue","a3b8ea"]], "sku": ""},
	{"id": "halo_moon", "name": "Moon Circlet", "slot": "headpiece", "tier": Tier.ROSE,
		"tints": [["Pearl","e5dfff"],["Wine","c28ba7"],["Lavender","b7a3df"]], "sku": ""},
	{"id": "tiara_moon_pearl", "name": "Moon-pearl Tiara", "slot": "headpiece", "tier": Tier.MOONLIT,
		"tints": [["Rose gold","ffffff"],["Moonlit","c1c9f5"],["Dried rose","e3a9b4"]], "sku": ""},
	{"id": "halo_crescent_stars", "name": "Crescent Star Halo", "slot": "headpiece", "tier": Tier.MOONLIT,
		"tints": [["Moonlight","ffffff"],["Lavender","c6b4ed"],["Rose","eab1bf"]], "sku": ""},
	{"id": "horns_silver_imp", "name": "Little Silver Horns", "slot": "headpiece", "tier": Tier.ROSE,
		"tints": [["Aged silver","ffffff"],["Wine","bb789d"],["Moon-blue","a3b8ea"]], "sku": ""},
	{"id": "comb_black_rose", "name": "Black Rose Comb", "slot": "headpiece", "tier": Tier.ROSE,
		"tints": [["Wine","ffffff"],["Dusk","b8a2cb"],["Blush","f0c4cc"]], "sku": ""},
	{"id": "bow_moon_satin", "name": "Moon-satin Bow", "slot": "headpiece", "tier": Tier.FADED,
		"tints": [["Lavender","ffffff"],["Rose","eab1bf"],["Moon-blue","b6c8ef"]], "sku": ""},
	{"id": "horns_ember", "name": "Ember Horns", "slot": "headpiece", "tier": Tier.LACE,
		"tints": [["Original","ffffff"]], "sku": ""},
	{"id": "tiara_frost", "name": "Frost Tiara", "slot": "headpiece", "tier": Tier.LACE,
		"tints": [["Original","ffffff"]], "sku": ""},
	{"id": "comb_blush_garden", "name": "Blush Garden", "slot": "headpiece", "tier": Tier.LACE,
		"tints": [["Original","ffffff"]], "sku": ""},
	{"id": "companion_pale_moth", "name": "Pale Moth Companion", "slot": "companion", "tier": Tier.LACE,
		"tints": [["Pearl","eee2ee"],["Lavender","c6b4ed"],["Dusk","a3a2cb"]], "sku": ""},
	{"id": "companion_rose_wisp", "name": "Rose Wisp Companion", "slot": "companion", "tier": Tier.ROSE,
		"tints": [["Rose","e9a2cf"],["Moon-blue","b6c8ef"],["Wine","af799e"]], "sku": ""},
	{"id":"wings_pale_moth","name":"Pale Moth Wings","slot":"wings","tier":Tier.LACE,"reward_only":true,
		"tints":[["Pearl","eee5f5"],["Lavender","bfa7e5"],["Moon-blue","a8c0eb"]],"sku":""},
	{"id":"wings_nocturne","name":"Nocturne Wings","slot":"wings","tier":Tier.ROSE,"reward_only":true,
		"tints":[["Dusk","b8a2cb"],["Wine","b388a6"],["Silver","d1c9df"]],"sku":""},
	{"id":"hook_rose_gold_laureate","name":"Rose Gold Laureate","slot":"hook","tier":Tier.MOONLIT,"secret":true,"art_id":"hook_moonclasp","living":"gleam","light":"ffe2d2",
		"tints":[["Rose Gold","e6ab9a"]],"sku":""},
	{"id":"trail_rose_petals","name":"Falling Rose Petals","slot":"trail","tier":Tier.FADED,
		"tints":[["Rose","dca0c3"],["Wine","aa678c"],["Pearl","e9d8e9"]],"sku":""},
	{"id":"trail_moon_dust","name":"Moon Dust","slot":"trail","tier":Tier.ROSE,
		"tints":[["Moon-blue","bbd0f7"],["Lavender","c9b0f1"],["Silver","e6e3ff"]],"sku":""},
	{"id":"halo_ink_spore","name":"Inkspore Halo","slot":"headpiece","tier":Tier.LACE,"reward_only":true,"requirement":"Clear The Spore Sea.","clear_room":"lucid_spore_room",
		"tints":[["Original","dbc3f0"],["Dusk","d8a996"],["Moonlight","b6e0d6"]],"sku":""},
	{"id":"trail_jade_pollen","name":"Jade Pollen","slot":"trail","tier":Tier.LACE,"reward_only":true,"requirement":"Clear Glasscap Steps.","clear_room":"spore_glasscap",
		"tints":[["Original","b7e5d6"],["Dusk","d4c6f4"],["Moonlight","e8d2a6"]],"sku":""},
	{"id":"companion_lantern_slug","name":"Lantern Snail","slot":"companion","tier":Tier.ROSE,"reward_only":true,"requirement":"Clear Prism Sluice.","clear_room":"spore_prism_sluice",
		"tints":[["Original","e2c6e8"],["Dusk","e4bfb0"],["Moonlight","b3d9d4"]],"sku":""},
	{"id":"halo_jade_caps","name":"Jadecap Circlet","slot":"headpiece","tier":Tier.ROSE,"reward_only":true,"requirement":"Clear Velvet Reversal.","clear_room":"spore_velvet_reversal",
		"tints":[["Original","b9ded5"],["Dusk","c8b3ee"],["Moonlight","eac3c2"]],"sku":""},
	{"id":"companion_vesper_moth","name":"Vesper Moth","slot":"companion","tier":Tier.MOONLIT,"reward_only":true,"requirement":"Clear The Mycelium Heart.","clear_room":"spore_mycelium_heart","living":"dust","light":"ffe0f4",
		"tints":[["Original","cab1e8"],["Dusk","e2caaf"],["Moonlight","b2dadc"]],"sku":""},
	{"id":"trail_ember_spores","name":"Ember Spores","slot":"trail","tier":Tier.MOONLIT,"reward_only":true,"requirement":"Find the off-route watch in Velvet Reversal.","watch":"spore_velvet_secret","living":"flame","light":"ff8a4a",
		"tints":[["Original","f6c0b4"],["Dusk","d8b2f3"],["Moonlight","e2d3ab"]],"sku":""},
	# Cut from the four painted looks in art/concept/cosmetics/ by tools/cut_painted_gear.py.
	# `grip`: where she holds a hook, as a share of its painted part. `spin`: how fast a round spell turns.
	# `drift`: prismatic; bands of colour pass over it in this many seconds (effects/colour_drift.gdshaderinc).
	# `living`: how light moves on a rare piece, one of LIVING, and `light` its colour. The tier sets how strongly.
	# `chain` and `strike`: an Eternal hook's own chain (effects/hook_chain.gdshaderinc) and its own
	# effect where it bites (effects/eternal_strike.gd). Other hooks keep the silver chains and the sparks.
	{"id":"hook_dark_matter","name":"Dark Matter Hook","slot":"hook","tier":Tier.ETERNAL,"grip":Vector2(0.25,0.29),"living":"void","light":"ff2c50",
		"chain":{"name":"Black iron and blood rose","motion":2,"deep":"12040a","metal":"7a1230","polish":"ee5a74","light":"ff1f45"},
		"strike":{"style":"collapse","light":"ff2448","polish":"ffc2ca"},
		"tints":[["Blood rose","ffffff"],["Nightshade","a98cf0"],["Ash","b9b4c4"]],"sku":""},
	{"id":"hook_reaper_crescent","name":"Reaper Crescent Hook","slot":"hook","tier":Tier.MOONLIT,"grip":Vector2(0.21,0.22),"living":"flame","light":"b06cff",
		"tints":[["Violet","ffffff"],["Moon-blue","9fb8f5"],["Rose","f0a3c4"]],"sku":""},
	{"id":"hook_prism_aurora","name":"Prism Aurora Hook","slot":"hook","tier":Tier.MOONLIT,"grip":Vector2(0.26,0.34),"drift":7.0,
		"tints":[["Aurora","ffffff"],["Dawn","ffb8d0"],["Frost","a8e0ff"]],"sku":""},
	{"id":"glow_orrery","name":"Keeper of Hours Orrery","slot":"spell_glow","tier":Tier.ETERNAL,"spin":0.7,"living":"clockwork","light":"ffe6a6",
		"tints":[["Antique gold","efcf8e"],["Moon silver","d5dcf2"],["Ember","ff9a5a"]],"sku":""},
	{"id":"glow_void_rose","name":"Void Petals","slot":"spell_glow","tier":Tier.MOONLIT,"spin":-2.6,"living":"void","light":"b070ff",
		"tints":[["Violet","a878f0"],["Wine","c8648c"],["Moon-blue","86a4f0"]],"sku":""},
	{"id":"glow_prism_swirl","name":"Prism Swirl","slot":"spell_glow","tier":Tier.MOONLIT,"spin":2.4,"drift":7.0,
		"tints":[["Aurora","e6ccff"],["Dawn","ffb8d8"],["Frost","a8e6ff"]],"sku":""},
	{"id":"companion_lantern_moth","name":"Lantern Moth","slot":"companion","tier":Tier.ROSE,
		"tints":[["Crimson","ffffff"],["Lavender","c6b4ed"],["Amber","f0c890"]],"sku":""},
	{"id":"companion_clockwork_owl","name":"Clockwork Owl","slot":"companion","tier":Tier.MOONLIT,"living":"clockwork","light":"ffdf9c",
		"tints":[["Brass","ffffff"],["Silver","c8d0ea"],["Copper","eaa890"]],"sku":""},
	{"id":"companion_violet_butterfly","name":"Violet Butterfly","slot":"companion","tier":Tier.LACE,
		"tints":[["Violet","ffffff"],["Rose","f3a7c8"],["Moon-blue","a8c0f5"]],"sku":""},
	{"id":"companion_prism_butterfly","name":"Prism Butterfly","slot":"companion","tier":Tier.ROSE,"drift":7.0,
		"tints":[["Aurora","ffffff"],["Dawn","ffc0d4"],["Lilac","cdb8ff"]],"sku":""},
	# Eternal pieces with a shape of their own, drawn from 3D models by tools/character/studio/pet.py.
	# `size`: how long a hook is in her hand, in world pixels (others are 33). `cells`: seen from all round, one picture per cell. `model`: the thing itself, for the 3D view.
	{"id":"hook_soul_reaper","name":"Soul Reaper","slot":"hook","tier":Tier.ETERNAL,"grip":Vector2(0.42,0.5),"size":76.0,
		"cells":Vector2i(8,6),"model":"res://art/parlour/world/hook_soul_reaper_model.glb","living":"flame","light":"9a5cff",
		"chain":{"name":"Chrome violet","motion":0,"deep":"1a0838","metal":"6a24d8","polish":"c9a2ff","light":"8a3cff"},
		"strike":{"style":"souls","light":"7a34ff","polish":"e6d4ff"},
		"tints":[["Violet flame","ffffff"],["Blood moon","ff9aa8"],["Frostfire","a8d8ff"]],"sku":""},
	# `flame`: what glows on the model; violet unless it says so.
	{"id":"hook_rose_scythe","name":"Rose Scythe","slot":"hook","tier":Tier.ETERNAL,"grip":Vector2(0.39,0.5),"size":82.0,
		"cells":Vector2i(8,6),"model":"res://art/parlour/world/hook_rose_scythe_model.glb","flame":Color(0.74,0.27,0.48),"living":"gleam","light":"ff86b4",
		"chain":{"name":"Rose gold in bloom","motion":3,"deep":"3a1020","metal":"cf6a7c","polish":"ffdccf","light":"ff4f8e"},
		"strike":{"style":"bloom","light":"d32a5e","polish":"ffdbe6"},
		"tints":[["Rose","ffffff"],["Blood moon","ff9a9a"],["Orchid","e0b0ff"]],"sku":""},
	{"id":"companion_little_reaper","name":"Little Reaper","slot":"companion","tier":Tier.ETERNAL,"cells":Vector2i(8,6),"size":42.0,"living":"flame","light":"a874ff",
		"tints":[["Violet","ffffff"],["Rose","ffb0d0"],["Moon-blue","a8c8ff"]],"sku":""},
	# Headpieces of the same looks: tools/character/studio/examples/storybook_headpieces.json.
	{"id":"crown_bramble_ruby","name":"Bramble Ruby Crown","slot":"headpiece","tier":Tier.MOONLIT,
		"tints":[["Ruby","ffffff"],["Dusk","b8a2cb"],["Moon-blue","a3b8ea"]],"sku":""},
	{"id":"horns_violet_reaper","name":"Violet Reaper Horns","slot":"headpiece","tier":Tier.ROSE,
		"tints":[["Violet","ffffff"],["Rose","f3a7c8"],["Moon-blue","a8c0f5"]],"sku":""},
	{"id":"horns_prism","name":"Prism Horns","slot":"headpiece","tier":Tier.MOONLIT,"drift":7.0,
		"tints":[["Aurora","ffffff"],["Dawn","ffc0d4"],["Frost","b8e4ff"]],"sku":""},
	{"id":"clockwork_crown","name":"Clockwork Crown","slot":"headpiece","tier":Tier.MOONLIT,
		"tints":[["Brass","ffffff"],["Silver","c8d0ea"],["Copper","eaa890"]],"sku":""},
	# Wings: tools/character/studio/wings.py.
	{"id":"wings_black_lace","name":"Black Lace Wings","slot":"wings","tier":Tier.LACE,
		"tints":[["Violet","ffffff"],["Wine","ff9ab4"],["Moon-blue","a8c8ff"]],"sku":""},
	{"id":"wings_rose_petal","name":"Rose Petal Wings","slot":"wings","tier":Tier.ROSE,
		"tints":[["Crimson","ffffff"],["Plum","b890e0"],["Blush","ffd8dc"]],"sku":""},
	{"id":"wings_frost","name":"Frostglass Wings","slot":"wings","tier":Tier.ROSE,
		"tints":[["Ice","ffffff"],["Lilac","d8b8ff"],["Rose","ffc0d8"]],"sku":""},
	{"id":"wings_clockwork","name":"Clockwork Wings","slot":"wings","tier":Tier.MOONLIT,
		"tints":[["Brass","ffffff"],["Silver","c8d0ea"],["Copper","eaa890"]],"sku":""},
	{"id":"wings_stained_glass","name":"Cathedral Glass Wings","slot":"wings","tier":Tier.MOONLIT,
		"tints":[["Rose window","ffffff"],["Dusk","c0a8f0"],["Dawn","ffd0b0"]],"sku":""},
	# Trails of the same looks: tools/draw_trails.py.
	{"id":"trail_crimson_petals","name":"Crimson Petals","slot":"trail","tier":Tier.ROSE,
		"tints":[["Crimson","ffffff"],["Plum","c08ac8"],["Blush","ffd0d0"]],"sku":""},
	{"id":"trail_violet_petals","name":"Violet Petals","slot":"trail","tier":Tier.ROSE,
		"tints":[["Violet","ffffff"],["Moon-blue","a8c8ff"],["Orchid","ffb8ea"]],"sku":""},
	{"id":"trail_prism_stardust","name":"Prism Stardust","slot":"trail","tier":Tier.MOONLIT,"drift":7.0,
		"tints":[["Aurora","ffffff"],["Dawn","ffc8d8"],["Frost","c0e8ff"]],"sku":""},
	{"id":"trail_golden_hours","name":"Golden Hours","slot":"trail","tier":Tier.MOONLIT,"living":"clockwork","light":"ffe6a6",
		"tints":[["Gold","ffffff"],["Silver","d0d8f0"],["Copper","ffb898"]],"sku":""},
	# Everyday pieces from the cosmetics studio, so that the commonest tier has more than one dress to give.
	{"id":"dress_blue_stars","name":"Blue Stars Dress","slot":"dress","tier":Tier.FADED,"outfit":"blue_stars",
		"tints":[["Original","ffffff"],["Moonlit","b9b4f0"],["Blush","f6cfd6"]],"sku":""},
	{"id":"dress_black_dot","name":"Black Dot Dress","slot":"dress","tier":Tier.FADED,"outfit":"black_dot_dress",
		"tints":[["Original","ffffff"],["Moonlit","b9b4f0"],["Blush","f6cfd6"]],"sku":""},
	{"id":"hair_violet_braid","name":"Violet Braid","slot":"hairstyle","tier":Tier.FADED,"hair":"violet_braid",
		"tints":[["Violet","ffffff"]],"sku":""},
	{"id":"horns_black_imp_horns","name":"Little Black Horns","slot":"headpiece","tier":Tier.FADED,
		"tints":[["Original","ffffff"]],"sku":""},
	{"id":"horns_night_horns","name":"Night Horns","slot":"headpiece","tier":Tier.FADED,
		"tints":[["Original","ffffff"]],"sku":""},
	{"id":"tiara_sky_tiara","name":"Sky Tiara","slot":"headpiece","tier":Tier.FADED,
		"tints":[["Original","ffffff"]],"sku":""},
]
## Her figures. Everyone has them from the start; they are no finds, so chests, Thread and odds know nothing of them.
## Dresses, hairstyles and shoes are painted for each figure apart; the sheets in her folder say what she can wear.
## Everything else goes with each.
const MAIN_SKIN := "two_legs"   ## who a new game, or a save from before there were skins, starts as
const SKINS := [
	{"id":"","name":"Ghost Girl","note":"Most dresses and all hairstyles are made for her."},
	{"id":"two_legs","name":"Ghost Diva","note":"Her own white dress in every colour, the Black Lace Gown, Ribbon Pigtails, lace boots and stockings."},
]
const FITTED_SLOTS := ["dress","hairstyle","shoes"]
## Tint odds by index: the first tint is common, the last is rare.
const TINT_ODDS := [70.0, 25.0, 5.0]
const CHAIN_NAMES := ["Polished silver", "Moonlit silver", "Rose-gold silver"]
const CHAIN_COLORS := [Color.WHITE, Color("c1b6ff"), Color("eab1bf")]
## Autoload scripts are parsed before PNG import on a clean editor checkout.
## Keep paths as data; resolve imported textures only when gameplay requests them.
const HOOK_HEAD_PATHS := ["res://art/ui/hook_head.png", "res://art/ui/hook_head_wine.png", "res://art/ui/hook_head_blush.png"]
var _hook_heads: Dictionary = {}
var _secret_head: Texture2D
var _variant_art: Dictionary = {}
const ATLASES := preload("res://player/animation_atlases.gd")
const PAINTED := preload("res://art/painted_texture_source.gd")

var owned: Array[Dictionary] = []          ## rolled or bought instances
var equipped: Dictionary = {}              ## slot -> instance index in `owned`
var skin := ""                            ## which figure she is, one of SKINS; "" is the first
var thread := 0
var rolls_since_rose := 0
var rolls_since_moonlit := 0
var total_rolls := 0
var chests: Array[String] = []             ## Memory Chests waiting to be opened, by how each was earned
var chests_earned: Array[String] = []      ## every chest ever given, so that each one comes only once
var daily_watches := 0                     ## days on which the Daily Moon Circuit was solved
var last_daily := ""
var save_path := SAVE_PATH                 ## tests point this elsewhere


func _ready() -> void:
	load_game()
	check_secret_watch_reward()
	check_secret_wing_rewards()
	check_prestige_reward()
	check_spore_rewards()
	check_chest_rewards()


# ---------------------------------------------------------------------------- catalog

func item(id: String) -> Dictionary:
	for entry: Dictionary in CATALOG:
		if entry.id == id:
			return entry
	return {}


func items_of_tier(tier: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for entry: Dictionary in CATALOG:
		if entry.tier == tier and not entry.get("secret",false) and not entry.get("reward_only",false) and not entry.get("preview_only",false):
			out.append(entry)
	return out


## What a chest can hold: only pieces whose wearable painting exists.
var _chest_pools: Dictionary = {}
func chest_pool(tier: int) -> Array[Dictionary]:
	if not _chest_pools.has(tier):
		var pool: Array[Dictionary] = []
		for entry: Dictionary in items_of_tier(tier):
			if cosmetic_art_available(str(entry.id)):
				pool.append(entry)
		_chest_pools[tier] = pool
	return _chest_pools[tier]


## The odds the player sees right now, including any active pity guarantee. A tier with nothing
## to give yet counts as zero and its share goes to the others, so what is shown is what is rolled.
func current_odds() -> Array[float]:
	var floor_tier := _pity_floor()
	var pools: Array = []
	for t in TIER_ODDS.size():
		pools.append([] if t < floor_tier else chest_pool(t))
	return _shared_odds(pools)


## TIER_ODDS over the tiers that have something in them, in percent.
static func _shared_odds(pools: Array) -> Array[float]:
	var odds: Array[float] = []
	var total := 0.0
	for t in TIER_ODDS.size():
		odds.append(0.0 if pools[t].is_empty() else TIER_ODDS[t])
		total += odds[t]
	for t in odds.size():
		odds[t] = odds[t] / total * 100.0 if total > 0.0 else 0.0
	return odds


func _pity_floor() -> int:
	if rolls_since_moonlit >= PITY_MOONLIT - 1:
		return Tier.MOONLIT
	if rolls_since_rose >= PITY_ROSE - 1:
		return Tier.ROSE
	return Tier.FADED


# ---------------------------------------------------------------------------- rolling

## One earned roll. `rng` is injectable so tests are deterministic.
func roll(rng: RandomNumberGenerator = null) -> Dictionary:
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	var tier := _weighted(rng, current_odds())
	var pool := chest_pool(tier)
	var entry: Dictionary = pool[rng.randi_range(0, pool.size() - 1)]
	var tint := mini(_weighted(rng, TINT_ODDS), entry.tints.size() - 1)
	var wear := _weighted(rng, WEAR_ODDS)
	var shimmer := tier >= Tier.MOONLIT and rng.randf() < SHIMMER_CHANCE
	var instance := {
		"id": entry.id, "tier": tier, "tint": tint, "wear": wear, "shimmer": shimmer,
		"source": "earned", "roll_seed": rng.randi(),
	}
	if entry.slot == "hook":
		instance["chain_variant"] = _weighted(rng, TINT_ODDS)
	instance["code"] = roll_code(instance)

	total_rolls += 1
	rolls_since_rose = 0 if tier >= Tier.ROSE else rolls_since_rose + 1
	rolls_since_moonlit = 0 if tier >= Tier.MOONLIT else rolls_since_moonlit + 1

	instance["duplicate"] = _owns_same_look(instance)
	if instance.duplicate:
		thread += THREAD_PER_DUPLICATE[tier]
	else:
		owned.append(instance)
	save_game()
	collection_changed.emit()
	return instance


## Permanent milestone rewards; only persisted, distinct campaign achievements count.
const PRESTIGE_HOOK := "hook_rose_gold_laureate"
const PALE_MOTH_SECRET_COUNT := 1
const NOCTURNE_SECRET_COUNT := 6
const PRESTIGE_ROSE_GOLD_COUNT := 3

func _grant_achievement(id: String, source: String) -> Dictionary:
	if has_seen(id):
		return {}
	var entry := item(id)
	if entry.is_empty():
		return {}
	var instance := {"id":id,"tier":int(entry.tier),"tint":0,"wear":0,"shimmer":false,"source":source,"roll_seed":0}
	if entry.slot=="hook":
		instance["chain_variant"] = 2
	instance["code"] = roll_code(instance)
	owned.append(instance)
	save_game()
	collection_changed.emit()
	return instance

func check_secret_wing_rewards(watch_path: String = WATCH_SAVE_PATH) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var watches := ConfigFile.new()
	if watches.load(watch_path)!=OK:
		return result
	var count := 0
	for id in SECRET_WATCH_IDS:
		if watches.get_value("watches",id,false)==true:
			count += 1
	for milestone in [[PALE_MOTH_SECRET_COUNT,"wings_pale_moth"],[NOCTURNE_SECRET_COUNT,"wings_nocturne"]]:
		if count>=int(milestone[0]):
			var reward := _grant_achievement(str(milestone[1]),"secret_collection")
			if not reward.is_empty():
				result.append(reward)
	return result

func check_prestige_reward(record_path: String = StopwatchRecords.SAVE_PATH) -> Dictionary:
	if has_seen(PRESTIGE_HOOK):
		return {}
	var records := StopwatchRecords.new(record_path)
	var count := 0
	for room_id in StopwatchRecords.ROOMS:
		if int(records.entry(room_id).tier)==3:
			count += 1
	if count<PRESTIGE_ROSE_GOLD_COUNT:
		return {}
	return _grant_achievement(PRESTIGE_HOOK,"rose_gold_trophies")


func check_spore_rewards(record_path: String = StopwatchRecords.SAVE_PATH, watch_path: String = WATCH_SAVE_PATH) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var records := StopwatchRecords.new(record_path)
	var watches := ConfigFile.new()
	watches.load(watch_path)
	for entry: Dictionary in CATALOG:
		var cleared := entry.has("clear_room") and int(records.entry(str(entry.get("clear_room",""))).clears) > 0
		var discovered := entry.has("watch") and bool(watches.get_value("watches",str(entry.get("watch","")),false))
		if cleared or discovered:
			var reward := _grant_achievement(str(entry.id),"spore_wing")
			if not reward.is_empty():
				result.append(reward)
	return result

## The black gown is only ever earned: by getting out some way the room never meant.
const SHORTCUT_DRESS := "dress_gothic"
func check_shortcut_reward() -> Dictionary:
	return _grant_achievement(SHORTCUT_DRESS,"shortcut")

## A piece that belongs to one room, given for solving it the way it asks.
func check_room_gift(room_id: String) -> Dictionary:
	for entry: Dictionary in CATALOG:
		if str(entry.get("solve_room","")) == room_id:
			return _grant_achievement(str(entry.id),"solved:" + room_id)
	return {}

## Some rooms also give a surprise for it, once each: anything from the Memory Chest at its usual
## odds, but never something she already has while there is something new to find.
func check_shortcut_surprise(room_id: String, rng: RandomNumberGenerator = null) -> Dictionary:
	var source := "shortcut:" + room_id
	for inst: Dictionary in owned:
		if str(inst.get("source","")) == source:
			return {}
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	var pools := _surprise_pools()
	var picked := _weighted(rng, _shared_odds(pools))
	if pools[picked].is_empty():
		return {}
	var entry: Dictionary = pools[picked][rng.randi_range(0, pools[picked].size() - 1)]
	var instance := {"id":entry.id,"tier":int(entry.tier),"tint":mini(_weighted(rng, TINT_ODDS), entry.tints.size() - 1),"wear":0,"shimmer":false,"source":source,"roll_seed":rng.randi()}
	if entry.slot == "hook":
		instance["chain_variant"] = _weighted(rng, TINT_ODDS)
	instance["code"] = roll_code(instance)
	owned.append(instance)
	save_game()
	collection_changed.emit()
	return instance

## Everything that is still new to her, by tier; the whole chest again once nothing is.
func _surprise_pools() -> Array:
	var pools: Array = []
	for only_new: bool in [true, false]:
		pools.clear()
		var any := false
		for tier in TIER_ODDS.size():
			var pool := chest_pool(tier).filter(func(entry: Dictionary) -> bool:
				return not (only_new and has_seen(str(entry.id))))
			pools.append(pool)
			any = any or not pool.is_empty()
		if any:
			break
	return pools


# ---------------------------------------------------------------------------- memory chests

## Chests are earned by playing and never sold (docs/GAME_DESIGN.md §6): one for finishing each
## wing, one for every third pocket watch, and one the first time she leaves certain rooms her
## own way. They are saved the moment they are earned; what is inside is decided on opening.
const WATCHES_PER_CHEST := 3
const EXTRA_WATCH_IDS := ["spore_velvet_secret"]
const WINGS := [["clockwork", 0, 6], ["second", 6, 12], ["violet", 12, 20]]  ## name, first and past-the-last room
const SHORTCUT_CHEST := "shortcut:"

## Put one chest aside for her, once per source. False when she has already had it.
func earn_chest(source: String) -> bool:
	if source in chests_earned:
		return false
	for inst: Dictionary in owned:
		if str(inst.get("source","")) == source:
			return false  # given straight into her hands before there were chests
	chests_earned.append(source)
	chests.append(source)
	save_game()
	collection_changed.emit()
	return true

## Hidden watches found in rooms, and one more for each day the Daily Moon Circuit was solved.
func watch_total(watch_path: String = WATCH_SAVE_PATH) -> int:
	var watches := ConfigFile.new()
	watches.load(watch_path)
	var count := daily_watches
	for id: String in SECRET_WATCH_IDS + EXTRA_WATCH_IDS:
		if watches.get_value("watches", id, false) == true:
			count += 1
	return count

## Chests for progress that is already saved. Returns only the ones that are new.
func check_chest_rewards(watch_path: String = WATCH_SAVE_PATH, record_path: String = StopwatchRecords.SAVE_PATH) -> Array[String]:
	var sources: Array[String] = []
	@warning_ignore("integer_division")
	for n in watch_total(watch_path) / WATCHES_PER_CHEST:
		sources.append("watches:%d" % (n + 1))
	var records := StopwatchRecords.new(record_path)
	for wing: Array in WINGS:
		if range(wing[1], wing[2]).all(func(i: int) -> bool: return int(records.entry(StopwatchRecords.ROOMS[i]).clears) > 0):
			sources.append("wing:" + str(wing[0]))
	return sources.filter(earn_chest)

## One watch for a day's circuit, however often it is played; no streaks to keep.
func count_daily(day: String) -> bool:
	if day.is_empty() or day == last_daily:
		return false
	last_daily = day
	daily_watches += 1
	save_game()
	return true

## The exact odds for the chest in front of her.
func chest_odds(source: String) -> Array[float]:
	return _shared_odds(_surprise_pools()) if source.begins_with(SHORTCUT_CHEST) else current_odds()

## Open one waiting chest: it is gone and its piece is hers in the same save.
func open_chest(source: String, rng: RandomNumberGenerator = null) -> Dictionary:
	if source not in chests:
		return {}
	chests.erase(source)
	if source.begins_with(SHORTCUT_CHEST):
		return check_shortcut_surprise(source.trim_prefix(SHORTCUT_CHEST), rng)
	return roll(rng)

func chest_reason(source: String) -> String:
	match source.get_slice(":", 0):
		"shortcut": return "For leaving a room her own way. It holds something new while there is any."
		"wing": return "For finishing a whole wing."
		"test": return "Added for testing."
	return "For %d pocket watches." % WATCHES_PER_CHEST

func unlock_requirement(entry: Dictionary) -> String:
	if entry.get("preview_only",false):
		return "Still on the Seamstress's bench. Try on only."
	if entry.has("requirement"):
		return str(entry.requirement)
	match str(entry.id):
		"wings_pale_moth":
			return "Find %d campaign watch." % PALE_MOTH_SECRET_COUNT
		"wings_nocturne":
			return "Find %d campaign watches." % NOCTURNE_SECRET_COUNT
		SECRET_HOOK:
			return "Find all %d campaign watches." % SECRET_WATCH_IDS.size()
		PRESTIGE_HOOK:
			return "Earn %d Rose Gold route trophies." % PRESTIGE_ROSE_GOLD_COUNT
	if not cosmetic_art_available(str(entry.id)):
		return "Not in any chest yet: its painting is unfinished."
	return "%s find in a Memory Chest. Chests come from %d pocket watches, a finished wing, or leaving some rooms your own way." % [TIER_NAMES[int(entry.tier)], WATCHES_PER_CHEST]

## Spend Thread on discovered looks. A SKU is also sold in the shop, not necessarily store-exclusive; earned catalog looks remain craftable.
func craft_status(id: String, tint: int) -> String:
	var entry := item(id)
	if entry.is_empty() or entry.get("secret",false) or not has_seen(id) or not cosmetic_art_available(id):
		return "Not craftable"
	if entry.get("reward_only",false) and not entry.has("clear_room") and not entry.has("watch") and not entry.has("shortcut") and not entry.has("solve_room"):
		return "Not craftable"
	if tint < 0 or tint >= entry.tints.size():
		return "Invalid colour"
	var instance := {"id":id,"tier":entry.tier,"tint":tint,"wear":0,"shimmer":false,"chain_variant":0}
	if _owns_same_look(instance):
		return "Already owned"
	if thread < THREAD_COST[entry.tier]:
		return "Not enough Thread"
	return ""

func craft(id: String, tint: int) -> bool:
	if not craft_status(id,tint).is_empty():
		return false
	var entry := item(id)
	var instance := {"id": id, "tier": entry.tier, "tint": tint, "wear": 0, "shimmer": false,
		"source": "crafted", "roll_seed": 0}
	instance["code"] = roll_code(instance)
	thread -= THREAD_COST[entry.tier]
	owned.append(instance)
	save_game()
	collection_changed.emit()
	return true


## Called by the Store after the platform confirms a purchase. Store items have a fixed look.
func grant_purchase(sku: String) -> bool:
	for entry: Dictionary in CATALOG:
		if entry.sku == sku and sku != "":
			var instance := {"id": entry.id, "tier": entry.tier, "tint": 0, "wear": 0, "shimmer": false,
				"source": "store", "roll_seed": 0}
			instance["code"] = roll_code(instance)
			if not _owns_same_look(instance):
				owned.append(instance)
				save_game()
				collection_changed.emit()
			return true
	return false


## Silent, deterministic collection reward. Existing completed saves qualify too.
func check_secret_watch_reward(watch_path: String = WATCH_SAVE_PATH) -> bool:
	if has_seen(SECRET_HOOK):
		return false
	var watches := ConfigFile.new()
	if watches.load(watch_path)!=OK:
		return false
	for id in SECRET_WATCH_IDS:
		if watches.get_value("watches",id,false)!=true:
			return false
	var instance := {"id":SECRET_HOOK,"tier":Tier.ETERNAL,"tint":0,"wear":0,"shimmer":false,"chain_variant":2,"source":"secret_collection","roll_seed":0}
	instance["code"] = roll_code(instance)
	owned.append(instance)
	save_game()
	collection_changed.emit()
	return true

func has_seen(id: String) -> bool:
	for inst: Dictionary in owned:
		if inst.id == id:
			return true
	return false


func _owns_same_look(instance: Dictionary) -> bool:
	for inst: Dictionary in owned:
		# An Eternal hook brings its own chain, so the silver one rolled with it makes no difference.
		if inst.id == instance.id and inst.tint == instance.tint and inst.wear == instance.wear \
				and inst.shimmer == instance.shimmer and (item(str(inst.id)).has("chain") or int(inst.get("chain_variant", 0)) == int(instance.get("chain_variant", 0))):
			return true
	return false


static func _weighted(rng: RandomNumberGenerator, weights: Array) -> int:
	var total := 0.0
	for w: float in weights:
		total += w
	var pick := rng.randf() * total
	for i in weights.size():
		pick -= weights[i]
		if pick < 0.0:
			return i
	return weights.size() - 1


## A shareable fingerprint, e.g. RC-7F3A-ROSE-T1W2S. Not an ownership token.
static func roll_code(instance: Dictionary) -> String:
	var hash_part := ("%s|%d|%d|%d" % [instance.id, instance.tint, instance.wear, int(instance.shimmer)]).md5_text().substr(0, 4).to_upper()
	var code := "RC-%s-%s-T%dW%d%s" % [hash_part, TIER_NAMES[instance.tier].to_upper(), instance.tint, instance.wear,
		"S" if instance.shimmer else ""]
	if instance.has("chain_variant"):
		code += "-C%d" % int(instance.chain_variant)
	return code


# ---------------------------------------------------------------------------- equip / look

func equip(index: int) -> void:
	if index < 0 or index >= owned.size():
		return
	var slot: String = item(owned[index].id).slot
	equipped[slot] = index
	save_game()
	equipped_changed.emit(slot)


## Return to the default visual for an existing slot without removing ownership.
func unequip(slot: String) -> void:
	if not equipped.has(slot):
		return
	equipped.erase(slot)
	save_game()
	equipped_changed.emit(slot)


func skin_available(id: String) -> bool:
	return SKINS.any(func(entry: Dictionary) -> bool: return entry.id == id) and (id == "" or ATLASES.has_set(id))

## What she has equipped stays equipped, also what this figure cannot wear.
func choose_skin(id: String) -> void:
	if id == skin or not skin_available(id):
		return
	skin = id
	save_game()
	equipped_changed.emit("skin")

## The sheets of a dress, hairstyle or pair of shoes as made for one figure; "" for a dress that is only another colour.
func piece_set(id: String, figure: String = "") -> String:
	var entry := item(id)
	var own := figure + "/" if figure != "" else ""
	if entry.has("outfit"):
		return own + str(entry.outfit)
	if entry.has("hair"):
		return own + "hair/" + str(entry.hair)
	if entry.has("shoes"):
		return own + "shoes/" + str(entry.shoes)
	return ""

## Whether this piece can be worn by the figure in `look`.
func fits(id: String, look: Dictionary) -> bool:
	var figure := str(look.get("skin",""))
	if not skin_available(figure):
		figure = ""
	var made := piece_set(id, figure)
	if made == "" or ATLASES.has_set(made):
		return true
	# What is not finished for anyone is still shown on the first figure.
	return figure == "" and not SKINS.any(func(other: Dictionary) -> bool: return ATLASES.has_set(piece_set(id, str(other.id))))

func describe(instance: Dictionary) -> String:
	var entry := item(instance.id)
	var tint_name: String = entry.tints[instance.tint][0]
	var result := "%s · %s · %s%s" % [entry.name, tint_name, WEARS[instance.wear], " · Shimmer" if instance.shimmer else ""]
	if entry.slot == "hook":
		result += " · " + str(entry.chain.name) if entry.has("chain") else " · " + CHAIN_NAMES[clampi(int(instance.get("chain_variant", 0)), 0, CHAIN_NAMES.size()-1)]
	return result


## What a chest just gave her, for the card: its tier and traits, or the Thread it became.
func describe_find(instance: Dictionary) -> String:
	var tier := int(instance.tier)
	if instance.get("duplicate", false):
		return "%s · already in your wardrobe: +%d Thread (now %d)" % [TIER_NAMES[tier], THREAD_PER_DUPLICATE[tier], thread]
	return "%s · %s · %s" % [TIER_NAMES[tier], describe(instance).split(" · ", true, 1)[1], str(instance.get("code", ""))]


## The colour the player sprite is tinted with for the equipped dress (the prototype's visible proof).
func dress_color() -> Color:
	if not equipped.has("dress"):
		return Color.WHITE
	var inst: Dictionary = owned[equipped.dress]
	var hex: String = item(inst.id).tints[inst.tint][1]
	return Color.WHITE.lerp(Color(hex), 0.55)


func _hook_head(index: int) -> Texture2D:
	var variant := clampi(index, 0, HOOK_HEAD_PATHS.size() - 1)
	if not _hook_heads.has(variant):
		var texture := ResourceLoader.load(HOOK_HEAD_PATHS[variant], "Texture2D") as Texture2D
		if texture != null:
			_hook_heads[variant] = texture
		return texture
	return _hook_heads[variant] as Texture2D


## Preserve the approved painted silhouette and alpha; give the secret skin
## a moonstone rose and antique-gold metal, cached on first use after import.
func secret_hook_texture() -> Texture2D:
	if _secret_head!=null:
		return _secret_head
	var base := _hook_head(0)
	if base==null:
		return null
	var pixels := base.get_image()
	if pixels.is_compressed() and pixels.decompress()!=OK:
		return base
	pixels.convert(Image.FORMAT_RGBA8)
	for y in pixels.get_height():
		for x in pixels.get_width():
			var p := pixels.get_pixel(x,y)
			if p.a<=0.0:
				continue
			var lum := p.r*0.299+p.g*0.587+p.b*0.114
			var rose := p.r>p.g*1.14 and p.r>p.b*1.02 and p.s>0.15
			var tint := Color("b8b0e8") if rose else Color("e6c181")
			var low := Color("292338") if rose else Color("332735")
			var high := Color("f4edff") if rose else Color("fff3dc")
			var recolor := low.lerp(tint,clampf(lum*1.65,0.0,1.0))
			recolor = recolor.lerp(high,smoothstep(0.58,1.0,lum))
			recolor.a = p.a
			pixels.set_pixel(x,y,recolor)
	_secret_head = ImageTexture.create_from_image(pixels)
	return _secret_head

## Both visual components are derived from ONE equipped hook instance.
## Old saves and fixed store/crafted items default to polished silver.
func hook_appearance() -> Dictionary:
	return hook_appearance_for(worn_instance("hook"))

const BLADE_GRIP := {"grip": Vector2(0.17, 0.42), "grip_angle": 0.0}  ## where the plain hooks are held

## A hook with a painting of its own, among them those from the cosmetics studio.
func painted_hook(id: String) -> bool:
	var entry := item(id)
	return entry.get("slot","")=="hook" and not entry.has("art_id") and (id in PAINTED.PAINTED_IDS or PAINTED.world(id)!=null)

func hook_appearance_for(instance: Dictionary) -> Dictionary:
	if instance.is_empty():
		return {"head": _hook_head(0), "chain": CHAIN_COLORS[0]}
	if item(str(instance.id)).get("slot", "") != "hook":
		return {"head": _hook_head(0), "chain": CHAIN_COLORS[0]}
	if instance.id == SECRET_HOOK:
		return {"head":secret_hook_texture(),"chain":Color("e5c692")}.merged(_rare_look(SECRET_HOOK))
	if instance.id==PRESTIGE_HOOK:
		if cosmetic_art_available(PRESTIGE_HOOK):
			return {"head":look_texture(PRESTIGE_HOOK),"head_tint":Color("e6ab9a"),"chain":Color("e6ab9a")}.merged(BLADE_GRIP).merged(_rare_look(PRESTIGE_HOOK))
		return {"head":_hook_head(0),"chain":CHAIN_COLORS[0]}
	if painted_hook(str(instance.id)):
		if not cosmetic_art_available(str(instance.id)):
			return {"head":_hook_head(0),"chain":CHAIN_COLORS[0]}
		var texture := look_texture(str(instance.id))
		return {"head":texture,"head_tint":Color.WHITE.lerp(look_tint(instance),0.30),"chain":CHAIN_COLORS[clampi(int(instance.get("chain_variant",0)),0,CHAIN_COLORS.size()-1)],
			"grip":item(str(instance.id)).get("grip",BLADE_GRIP.grip),"grip_angle":BLADE_GRIP.grip_angle,"size":float(item(str(instance.id)).get("size",33.0)),"cells":cells(str(instance.id)),"model":str(item(str(instance.id)).get("model",""))}.merged(_rare_look(str(instance.id)))
	return {
		"head": _hook_head(int(instance.get("tint", 0))),
		"chain": CHAIN_COLORS[clampi(int(instance.get("chain_variant", 0)), 0, CHAIN_COLORS.size()-1)]
	}


## The light on a hook, and for an Eternal one its own chain and strike.
func _rare_look(id: String) -> Dictionary:
	var entry := item(id)
	return {"shine":shine(id),"links":entry.get("chain",{}),"strike":entry.get("strike",{})}


# ---------------------------------------------------------------------------- save

func save_game() -> void:
	var f := FileAccess.open(save_path, FileAccess.WRITE)
	if f == null:
		push_warning("Wardrobe not saved: %s" % error_string(FileAccess.get_open_error()))
		return
	f.store_string(JSON.stringify({
		"version": 1, "owned": owned, "equipped": equipped, "skin": skin, "thread": thread,
		"rolls_since_rose": rolls_since_rose, "rolls_since_moonlit": rolls_since_moonlit,
		"total_rolls": total_rolls,
		"chests": chests, "chests_earned": chests_earned, "daily_watches": daily_watches, "last_daily": last_daily,
	}))


func load_game() -> void:
	reset()
	if not FileAccess.file_exists(save_path):
		skin = MAIN_SKIN
		return
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(save_path))
	if typeof(data) != TYPE_DICTIONARY or int(data.get("version", 0)) != 1:
		push_warning("Wardrobe save unreadable; starting empty.")
		return
	for inst: Dictionary in data.owned:
		if item(str(inst.id)).is_empty():
			continue
		for key in ["tier", "tint", "wear", "roll_seed"]:
			inst[key] = int(inst[key])
		if inst.has("chain_variant"):
			inst["chain_variant"] = clampi(int(inst.chain_variant), 0, CHAIN_NAMES.size()-1)
		owned.append(inst)
	for slot: String in data.equipped:
		var idx := int(data.equipped[slot])
		if idx >= 0 and idx < owned.size():
			equipped[slot] = idx
	thread = int(data.thread)
	rolls_since_rose = int(data.rolls_since_rose)
	rolls_since_moonlit = int(data.rolls_since_moonlit)
	total_rolls = int(data.total_rolls)
	# Saves from before the chests simply have none of these.
	for source: Variant in data.get("chests", []):
		chests.append(str(source))
	for source: Variant in data.get("chests_earned", []):
		chests_earned.append(str(source))
	daily_watches = maxi(0, int(data.get("daily_watches", 0)))
	last_daily = str(data.get("last_daily", ""))
	# Saves from before there were skins show the main girl; what was equipped stays equipped for the first one.
	var chosen := str(data.get("skin", MAIN_SKIN))
	skin = chosen if SKINS.any(func(entry: Dictionary) -> bool: return entry.id == chosen) else ""


func reset() -> void:
	owned.clear()
	equipped.clear()
	skin = ""
	thread = 0
	rolls_since_rose = 0
	rolls_since_moonlit = 0
	total_rolls = 0
	chests.clear()
	chests_earned.clear()
	daily_watches = 0
	last_daily = ""

## A preview instance is local data only; never inserted into owned/equipped.
func worn_instance(slot: String) -> Dictionary:
	var index := int(equipped.get(slot,-1))
	if index<0 or index>=owned.size():
		return {}
	return owned[index]

func look_tint(instance: Dictionary, fallback: Color = Color.WHITE) -> Color:
	if instance.is_empty():
		return fallback
	var entry := item(str(instance.get("id","")))
	if entry.is_empty():
		return fallback
	var index := clampi(int(instance.get("tint",0)),0,entry.tints.size()-1)
	return Color(str(entry.tints[index][1]))

## How many pictures of itself a turning pet has, across and down.
func cells(id: String) -> Vector2i:
	return item(id).get("cells",Vector2i.ONE)

## A piece on its own, for a reveal or a card: a turning pet or a trail of several pieces keeps many pictures in one file.
func single_texture(id: String) -> Texture2D:
	var texture := wearable_texture(id)
	if texture!=null and (cells(id)!=Vector2i.ONE or texture.get_width()>texture.get_height()*3):
		return wardrobe_icon(id)
	return texture

const LIVING := {"clockwork":1,"void":2,"flame":3,"dust":4,"gleam":5}   ## as numbered in colour_drift.gdshaderinc
var _shines: Dictionary = {}
## The moving light of a piece, ready for effects/drifting_piece.gd; empty for paint that stays as it is.
func shine(id: String) -> Dictionary:
	if not _shines.has(id):
		var entry := item(id)
		_shines[id] = {} if not entry.has("drift") and not entry.has("living") else {"drift":drift(id),
			"living":int(LIVING.get(entry.get("living",""),0)),"liveliness":1.0 if int(entry.tier)==Tier.ETERNAL else 0.6,
			"living_light":Color(str(entry.get("light","ffffff")))}
	return _shines[id]

## Seconds in which the colours of a prismatic piece pass over it, or 0.
func drift(id: String) -> float:
	return float(item(id).get("drift",0.0))

func spell_appearance() -> Dictionary:
	var inst := worn_instance("spell_glow")
	var id := str(inst.get("id",""))
	# Missing art is an installation problem, not an alternative cosmetic.
	if not cosmetic_art_available(id):
		return {"tint":Color("c6afff"),"style":""}
	return {"tint":look_tint(inst),"style":id}

func _art_id(id: String) -> String:
	return str(item(id).get("art_id",id))

func icon_texture(id: String) -> Texture2D:
	return PAINTED.icon(_art_id(id))

## The picture on its Wardrobe card (tools/wardrobe_cards.py); a new cosmetic falls back to its older icon.
func wardrobe_icon(id: String) -> Texture2D:
	var made := PAINTED.png("res://art/parlour/wardrobe/"+id+".png")
	return made if made!=null else icon_texture(id)

# Legacy card-only images remain available to the catalog, never as wearables.
const CARD_ONLY_LOOKS := ["ribbon_bone_lace","companion_midnight_watch","glow_lunar_requiem"]
func cosmetic_art_available(id: String) -> bool:
	var entry := item(id)
	if entry.has("shoes"):
		return SKINS.any(func(figure: Dictionary) -> bool: return ATLASES.texture("idle","body",piece_set(id, str(figure.id)))!=null)
	if entry.has("outfit") or entry.has("hair"):
		return SKINS.any(func(figure: Dictionary) -> bool: return ATLASES.has_set(piece_set(id, str(figure.id))))
	id = _art_id(id)
	return id not in CARD_ONLY_LOOKS and (id not in PAINTED.PAINTED_IDS or PAINTED.available(id))

func wearable_texture(id: String) -> Texture2D:
	if id.is_empty() or not cosmetic_art_available(id):
		return null
	return look_texture(id)

func look_texture(id: String) -> Texture2D:
	id = _art_id(id)
	var painted := PAINTED.world(id)
	if painted!=null:
		return painted
	if id in PAINTED.PAINTED_IDS:
		return null # no legacy vector or baked icon substitutions
	if id==SECRET_HOOK:
		return secret_hook_texture()
	if id=="hook_bleeding_heart":
		return _hook_head(0)
	if _variant_art.has(id):
		return _variant_art[id] as Texture2D
	var tex := PAINTED.png("res://art/parlour/"+id+".png")
	if tex!=null:
		_variant_art[id] = tex
	return tex

func hook_texture_for(instance: Dictionary) -> Texture2D:
	var id := str(instance.get("id",""))
	if id.is_empty() or id=="hook_bleeding_heart":
		return _hook_head(int(instance.get("tint",0)))
	return look_texture(id) if cells(id)==Vector2i.ONE else single_texture(id)

func equipped_look() -> Dictionary:
	var result := {}
	for slot: String in ["dress","hook","spell_glow","headpiece","companion","wings","trail","hairstyle","shoes"]:
		result[slot] = worn_instance(slot).duplicate(true)
	result["skin"] = skin
	return result

## What she wears, for AnimationAtlases.wear(). What has no sheets for her figure is left off.
func clothes_for(look: Dictionary) -> Dictionary:
	var dress: Dictionary = look.get("dress", {})
	var hair: Dictionary = look.get("hairstyle", {})
	var shoes: Dictionary = look.get("shoes", {})
	var result := {"outfit": "", "hair": "", "shoes": "", "skin": "", "color": dress_color_for(dress)}
	var figure := str(look.get("skin",""))
	if figure != "" and skin_available(figure):
		result.skin = figure
	if not dress.is_empty() and not fits(str(dress.id), look):
		result.color = Color.WHITE
	for worn: Array in [["outfit",dress],["hair",hair],["shoes",shoes]]:
		var piece: Dictionary = worn[1]
		if not piece.is_empty() and cosmetic_art_available(str(piece.id)) and fits(str(piece.id), look):
			result[worn[0]] = piece_set(str(piece.id), result.skin)
	return result

func dress_color_for(instance: Dictionary) -> Color:
	return Color.WHITE.lerp(look_tint(instance),0.55) if not instance.is_empty() else Color.WHITE
