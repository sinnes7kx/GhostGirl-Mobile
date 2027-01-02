extends Node
## The five rarities of a Memory Chest: each step is longer, louder and fuller than the one before,
## a second tap hurries it along, and only Rose and better shine.
## Run in a window with `-- --shots=<folder>` to save pictures of every rarity, the chest in a room,
## a hidden watch and the Parlour's cabinet.
const CHEST := preload("res://props/memory_chest.gd")
const OFFER := preload("res://ui/chest_offer.gd")
const RARITY := preload("res://effects/rarity.gd")
const NEW_ITEM := preload("res://ui/new_item.gd")
const WARDROBE := "user://chest_rarity_wardrobe.json"
var failures := 0
var shots := ""

func _ready() -> void:
	_run.call_deferred()

func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1

func until(ready_now: Callable, limit: int = 900) -> bool:
	for i in limit:
		if ready_now.call():
			return true
		await get_tree().process_frame
	return false

func shot(title: String) -> void:
	if shots == "":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(shots.path_join(title + ".png"))

func rising(values: Array) -> bool:
	for i in range(1, values.size()):
		if float(values[i]) <= float(values[i - 1]):
			return false
	return true

func _sounds() -> void:
	var lengths := []
	for tier in 5:
		var wav := load("res://audio/chest_open_%d.wav" % tier) as AudioStreamWAV
		lengths.append(wav.get_length())
		var hum := load("res://audio/chest_gather_%d.wav" % tier) as AudioStreamWAV
		check(absf(hum.get_length() - CHEST.HOLD[tier]) < 0.03, "%s: the hum ends as the lid goes" % Cosmetics.TIER_NAMES[tier])
	check(rising(lengths), "the opening rings longer with every rarity: %s" % [lengths])
	check(rising(CHEST.HOLD) and rising(CHEST.REST) and rising(CHEST.PIECES) and rising(CHEST.SPARKS), "the breath, the pause and the burst all grow")
	check(CHEST.HOLD[4] + CHEST.REST[4] <= 2.4, "and even the rarest is open in two and a half seconds")

func _shines() -> void:
	for tier in 5:
		check((RARITY.shine(tier, Color.WHITE) != null) == (tier >= 2), "%s %s" % [Cosmetics.TIER_NAMES[tier], "shines" if tier >= 2 else "is plain"])

func _find(tier: int) -> Dictionary:
	# Prefer something that is shown beside her, so that its shine can be seen.
	for entry: Dictionary in Cosmetics.chest_pool(tier):
		if str(entry.slot) not in ["dress", "hairstyle"]:
			return {"id": entry.id, "tier": tier, "tint": 0, "wear": 0, "shimmer": false}
	return {"id": Cosmetics.chest_pool(tier)[0].id, "tier": tier, "tint": 0, "wear": 0, "shimmer": false}

## One after another in a real room, beside her.
func _in_a_room() -> void:
	var room := load("res://rooms/second_hand.tscn").instantiate() as Room
	add_child(room)
	await get_tree().create_timer(1.2).timeout
	var hud := room.get_node("HUD")
	var spot: Vector2 = hud._chest_spot()
	for tier in 5:
		# A real offer, with a chest whose content is chosen here.
		Cosmetics.chests.assign(["test:%d" % tier])
		var offer := OFFER.new(Cosmetics.chests, room, spot)
		hud.add_child(offer)
		var chest: Node2D = offer.chest
		await chest.landed
		await get_tree().create_timer(0.35).timeout
		if tier == 0:
			await shot("room_closed")
		var began: float = chest.clock
		offer._asking = false
		offer.panel.hide()
		offer._got = _find(tier)
		chest.opened.disconnect(offer._reveal)
		chest.open(Cosmetics.TIER_COLORS[tier], tier)
		await get_tree().create_timer(CHEST.HOLD[tier] * 0.85).timeout
		await shot("room_%d_hold" % tier)
		await chest.released
		await get_tree().create_timer(0.10).timeout
		await shot("room_%d_burst" % tier)
		await get_tree().create_timer(0.18).timeout
		await shot("room_%d_open" % tier)
		await until(chest.is_open)
		check(absf(chest.clock - began - CHEST.HOLD[tier] - CHEST.REST[tier]) < 0.15, "%s opens in %.2f s" % [Cosmetics.TIER_NAMES[tier], chest.clock - began])
		chest.leave()
		await chest.tree_exited
		offer.queue_free()
	var quick := CHEST.new()
	quick.position = spot
	room.add_child(quick)
	await quick.landed
	quick.open(Cosmetics.TIER_COLORS[4], 4)
	quick.hurry()
	check(quick.clock < quick._release_at, "the tap that opens it does not skip it")
	await get_tree().create_timer(0.2).timeout
	quick.hurry()
	await get_tree().process_frame
	await get_tree().process_frame
	check(quick._rays.visible and not quick.is_open(), "a second tap throws the lid open at once")
	quick.hurry()
	check(quick.is_open(), "a third goes straight to the find")
	quick.leave()
	# The hidden watch, as she would find it.
	var watch := room.get_node("HiddenWatch")
	var player := room.get_node("Player") as Player
	watch.save_path = "user://chest_rarity_watch.cfg"
	watch.collected = false
	watch.position = player.position + Vector2(90 * player.facing, -55)
	watch.update_reveal(player, true)
	await get_tree().create_timer(0.5).timeout
	await shot("room_watch")
	check(watch.visible and not watch.collected, "the small watch shows")
	player.global_position = watch.global_position + Vector2(-42, 40)
	watch.update_reveal(player, true)
	check(watch.collected, "and is picked up from as far away as before")
	await get_tree().create_timer(0.2).timeout
	await shot("room_watch_pickup")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://chest_rarity_watch.cfg"))
	room.queue_free()
	await get_tree().process_frame

func _cards() -> void:
	for tier in 5:
		var find := _find(tier)
		var card := NEW_ITEM.new(str(find.id), Cosmetics.describe_find(find), find)
		add_child(card)
		var last := 0.0
		for moment: float in [0.2, 0.62, 0.85, 1.2, 2.0, 3.6]:
			await get_tree().create_timer(moment - last).timeout
			last = moment
			await shot("card_%d_%d" % [tier, roundi(moment * 100.0)])
			if last == 0.85:
				check(card._storm.visible and card._confetti.size() == (5 if tier >= 3 else 3), "%s fills the screen" % Cosmetics.TIER_NAMES[tier])
		await until(func() -> bool: return not card._storm.visible, 400)
		check(not card._storm.visible, "and it clears away again")
		check((card._piece != null and card._piece.material != null) == (tier >= 2), "%s on its card" % Cosmetics.TIER_NAMES[tier])
		card.queue_free()
		await get_tree().process_frame

func _parlour() -> void:
	Cosmetics.owned.clear()
	for tier in 5:
		for entry: Dictionary in Cosmetics.chest_pool(tier).slice(0, 3):
			Cosmetics.owned.append({"id": entry.id, "tier": tier, "tint": 0, "wear": 0, "shimmer": false})
	Cosmetics.chests.append("test:1")
	var hub = load("res://rooms/seamstress.tscn").instantiate()
	add_child(hub)
	await get_tree().create_timer(0.4).timeout
	for i in hub._display_pieces.size():
		hub._display_pieces[i].texture = StopwatchRecords.texture_for(i % 4)
		hub._display_pieces[i].show()
	hub._display_backing.show()
	hub._layout_display(hub._paint_rect())
	await shot("parlour_cabinet")
	var tall: float = hub._display_pieces[0].texture.get_height() * hub._display_pieces[0].scale.y
	check(tall < hub._display_backing.size.y * 0.4, "the cabinet's stopwatches fit in the cabinet: %.0f px" % tall)
	hub._open_chests()
	await until(func() -> bool: return hub._chest_offer._asking)
	await get_tree().create_timer(0.4).timeout
	await shot("parlour_chest")
	hub._chest_offer.keep()
	await get_tree().create_timer(0.4).timeout
	hub._open_shop(false)
	hub.find_child("AllCosmetics",true,false).pressed.emit()
	await get_tree().create_timer(0.8).timeout
	await shot("wardrobe")
	hub.queue_free()
	await get_tree().process_frame

func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			shots = arg.trim_prefix("--shots=")
	Cosmetics.save_path = WARDROBE
	Cosmetics.reset()
	_sounds()
	_shines()
	await _in_a_room()
	await _cards()
	await _parlour()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(WARDROBE))
	print("RESULT %d failures" % failures)
	await preload("res://tests/test_shutdown.gd").finish(self, failures)
