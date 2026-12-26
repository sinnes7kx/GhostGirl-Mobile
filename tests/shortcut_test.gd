extends Node
## The clever way out of the Weighed Door: over the gate from its second ring, with real input.
## Also the gate that waits for her, the hidden petal, and what each of them gives.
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
func fresh_room() -> Room:
	var room := load("res://rooms/weighed_door.tscn").instantiate() as Room
	get_tree().root.add_child(room)
	await frames(20)
	return room

func _run() -> void:
	Cosmetics.save_path = "user://test_shortcut.json"
	Cosmetics.reset()
	check(not Cosmetics.items_of_tier(int(Cosmetics.item("dress_gothic").tier)).has(Cosmetics.item("dress_gothic")),"the black gown is never rolled")
	Cosmetics.thread = 9999
	check(not Cosmetics.craft("dress_gothic",0) and not Cosmetics.has_seen("dress_gothic"),"nor can it be sewn before it is earned")

	var room := await fresh_room()
	var gate := room.get_node("Gate") as Gate
	var p := room.get_node("Player") as Player
	gate.set_open(true)
	await frames(30)
	check(gate.is_open and not gate.raised and gate._lift<0.01,"with its condition met the gate waits while she is far")
	p.global_position = Vector2(1150,619)
	await frames(60)
	check(gate.raised and gate._lift>150.0,"and rises as she walks up")
	room._on_exit()
	check(not room.off_route and not Cosmetics.has_seen("dress_gothic"),"leaving by it is the ordinary way")
	room.queue_free()
	await frames(4)

	room = await fresh_room()
	get_tree().current_scene = room
	gate = room.get_node("Gate") as Gate
	p = room.get_node("Player") as Player
	var ring := room.get_node("Ring") as HookRing
	var petal := room.get_node("HiddenPetal")
	var prior: int = Cosmetics.thread
	p.global_position = Vector2(640,619)
	await frames(12)
	Input.action_press("move_right")
	await frames(6)
	Input.action_press("jump")
	var threw := false
	var let_go := false
	var swings := 1
	var way := 1.0
	for i in 700:
		await frames(1)
		if i==14:
			Input.action_release("jump")
		if i>12 and not threw and p.candidate==ring:
			Input.action_press("hook")
			await frames(1)
			Input.action_release("hook")
			threw = true
		if threw and not let_go and p.hook_state==Player.Hook.SWINGING and signf(p.velocity.x)==-way:
			# Lean with the swing to make it bigger.
			way = -way
			swings += 1 if way>0.0 else 0
			Input.action_release("move_right")
			Input.action_release("move_left")
			Input.action_press("move_right" if way>0.0 else "move_left")
		if threw and not let_go and swings>=2 and p.hook_state==Player.Hook.SWINGING and p.global_position.x>ring.position.x+222.0 and p.velocity.x>0.0:
			Input.action_press("jump")
			await frames(1)
			Input.action_release("jump")
			let_go = true
		if room.is_solved:
			break
	Input.action_release("move_right")
	Input.action_release("jump")
	check(threw and let_go and room.is_solved,"a second, bigger swing on the second ring carries her out over the closed gate")
	check(room.off_route and not gate.is_open,"and the room knows it was not the intended way")
	check(petal._taken and petal.collected and Cosmetics.thread==prior+10,"the petal on that arc pays its thread once")
	check(Cosmetics.has_seen("dress_gothic"),"the Black Rose Gown is hers")
	var seen: int = Cosmetics.owned.size()
	check(Cosmetics.check_shortcut_reward().is_empty() and Cosmetics.owned.size()==seen,"and only once")
	await frames(110)
	var overlay := room.get_node("HUD").get_node_or_null("NewItem")
	get_tree().current_scene = self
	check(overlay!=null and overlay.item_id=="dress_gothic","it is introduced as a new item")
	if overlay!=null:
		overlay.wear_button.pressed.emit()
		await frames(50)
		check(str(Cosmetics.owned[int(Cosmetics.equipped.get("dress",-1))].id)=="dress_gothic","wear it at once")
	room.queue_free()
	await frames(4)
	print("RESULT %d failures" % failures)
	await preload("res://tests/test_shutdown.gd").finish(self,failures)
