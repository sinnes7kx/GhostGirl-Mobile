extends Node
## Lantern Bride over the closed gate: a Memory Chest with a piece new to her, once, before the next room.
var failures := 0
func _ready() -> void:
	_run.call_deferred()
func check(ok: bool,label: String) -> void:
	print(("PASS " if ok else "FAIL ")+label)
	if not ok:
		failures += 1
func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
func leave(open: bool) -> Room:
	var room := load("res://rooms/lantern_bride.tscn").instantiate() as Room
	get_tree().root.add_child(room)
	await frames(10)
	get_tree().current_scene = room
	if open:
		for candles in ["HighCandles","LowCandles"]:
			room.get_node(candles).lit = true
	room._on_exit()
	return room
func surprises() -> Array:
	return Cosmetics.owned.filter(func(inst: Dictionary) -> bool: return str(inst.get("source",""))=="shortcut:lantern_bride")
## The chest that drops for it: closed until she opens it, then the card with what was inside.
func open_chest(hud: Node) -> Control:
	for i in 400:
		if hud.chest_offer!=null and hud.chest_offer._asking:
			break
		await frames(1)
	if hud.chest_offer==null:
		return null
	hud.chest_offer.open()
	for i in 200:
		if is_instance_valid(hud.chest_offer.card):
			break
		await frames(1)
	return hud.chest_offer.card
## Over the gate of Velvet Reversal with neither socket charged: she walks into the exit behind it.
func velvet() -> void:
	Cosmetics.reset()
	Cosmetics._grant_achievement("dress_gothic","shortcut")
	var room := load("res://rooms/prototypes/spore_velvet_reversal.tscn").instantiate() as Room
	get_tree().root.add_child(room)
	await frames(10)
	get_tree().current_scene = room
	room._on_exit()
	check(not room.is_solved,"Velvet Reversal: nothing happens on the near side of the gate")
	var p := room.get_node("Player") as Player
	p.global_position = Vector2(1430,610)
	await frames(8)
	Input.action_press("move_right")
	for i in 120:
		await frames(1)
		if room.is_solved:
			break
	Input.action_release("move_right")
	check(room.is_solved and room.off_route and not room.get_node("Gate").is_open,"behind the shut gate the exit lets her out, as her own way")
	check(Cosmetics.chests.has("shortcut:spore_velvet_reversal"),"with a chest of its own")
	var overlay := await open_chest(room.get_node("HUD"))
	var got := Cosmetics.owned.filter(func(inst: Dictionary) -> bool: return str(inst.get("source",""))=="shortcut:spore_velvet_reversal")
	check(overlay!=null and not got.is_empty() and overlay.item_id==got[0].id,"shown to her")
	if overlay!=null:
		overlay._choose(false)
	await frames(60)
	check(room.get_node("HUD").get_node_or_null("SporeContinue")!=null,"and then the way onward")
	get_tree().current_scene = self
	room.queue_free()
	await frames(4)
func _run() -> void:
	Cosmetics.save_path = "user://surprise_test.json"
	Cosmetics.reset()
	var seen := {}
	var rng := RandomNumberGenerator.new()
	var sound := true
	for i in 300:
		rng.seed = i
		Cosmetics.owned.clear()
		var got := Cosmetics.check_shortcut_surprise("lantern_bride",rng)
		var entry := Cosmetics.item(str(got.get("id","")))
		sound = sound and not entry.is_empty() and not entry.get("secret",false) and not entry.get("reward_only",false) and Cosmetics.cosmetic_art_available(str(got.id))
		seen[got.get("id","")] = true
	if not sound:
		print("unwearable among ",seen.keys())
	check(sound and seen.size()>=8,"it is random, and always something she can wear: %d different" % seen.size())
	Cosmetics.reset()
	var twice := false
	for i in 40:
		var before := Cosmetics.owned.map(func(inst: Dictionary) -> String: return str(inst.id))
		var got := Cosmetics.check_shortcut_surprise("room_%d" % i,rng)
		if got.is_empty():
			twice = true
		elif i<8 and str(got.id) in before:
			twice = true
	check(not twice,"nothing twice while something is new, and never an empty hand after that")
	Cosmetics.reset()
	Cosmetics._grant_achievement("dress_gothic","shortcut")
	var room := await leave(false)
	check(room.off_route and Cosmetics.chests.has("shortcut:lantern_bride") and surprises().is_empty(),"over the closed gate, one chest, still closed")
	var overlay := await open_chest(room.get_node("HUD"))
	check(overlay!=null and surprises().size()==1 and overlay.item_id==surprises()[0].id,"and it is shown to her before the next room")
	if overlay!=null:
		overlay._choose(true)
	check(int(Cosmetics.equipped.get(Cosmetics.item(str(surprises()[0].id)).slot,-1))==1,"she can wear it at once")
	get_tree().current_scene = self
	room.queue_free()
	await frames(4)
	Cosmetics.load_game()
	check(surprises().size()==1 and Cosmetics.check_shortcut_surprise("lantern_bride").is_empty(),"it is saved, and comes only once")
	Cosmetics.reset()
	Cosmetics._grant_achievement("dress_gothic","shortcut")
	room = await leave(true)
	check(not room.off_route and surprises().is_empty(),"the ordinary way out gives no surprise")
	check(Cosmetics.has_seen("dress_bridal"),"but the mannequin's gown, for both candles")
	await frames(12)
	overlay = room.get_node("HUD").get_node_or_null("NewItem")
	check(overlay!=null and overlay.item_id=="dress_bridal","shown on her before the next room")
	check(Cosmetics.check_room_gift("lantern_bride").is_empty() and Cosmetics.check_room_gift("weighed_door").is_empty(),"once, and only from this room")
	get_tree().current_scene = self
	room.queue_free()
	await frames(4)
	await velvet()
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://surprise_test.json"))
	print("RESULT %d failures" % failures)
	await preload("res://tests/test_shutdown.gd").finish(self,failures)
