extends Node
var failures := 0
func _ready() -> void:
	_run.call_deferred()
func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1
func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
func tap(action: String) -> void:
	await tap_hold(action, 2)
func tap_hold(action: String, n: int) -> void:
	Input.action_press(action)
	await frames(n)
	Input.action_release(action)
func go(p: Player, x: float, jumping := false) -> void:
	var side := "move_right" if x > p.position.x else "move_left"
	var way := signf(x - p.position.x)
	Input.action_press(side)
	if jumping:
		Input.action_press("jump")
	for i in 400:
		await frames(1)
		if (x - p.position.x) * way <= 6.0:
			break
	Input.action_release(side)
	Input.action_release("jump")
	await frames(14)
func grab(p: Player, crate: Crate) -> void:
	if p.carried == null and crate.global_position.distance_to(p.global_position) > 70.0:
		await go(p, crate.position.x + 40.0 * signf(p.position.x - crate.position.x))
	if p.carried == null:
		await tap("hand")
	await frames(40)
func face(p: Player, way: int) -> void:
	await tap_hold("move_right" if way > 0 else "move_left", 2)
	await frames(8)
func hop(_p: Player, way: int, n: int) -> void:
	var side := "move_right" if way > 0 else "move_left"
	Input.action_press(side)
	Input.action_press("jump")
	await frames(n)
	Input.action_release(side)
	Input.action_release("jump")
	await frames(20)
func finish_with_crate(p: Player, _stone: Node2D, crate: Crate, _room: Room, far_plate: PressurePlate) -> void:
	await go(p, 460.0, true)
	await go(p, 1225.0)
	print("far bank ", p.position, " carrying ", p.carried != null)
	await go(p, 1300.0, true)
	await frames(20)
	print("step ", p.position)
	await tap_hold("hand", 50)
	await frames(70)
	print("placed ", crate.position, " pressed ", far_plate.pressed)
func _run() -> void:
	var previous := load("res://rooms/lantern_bride.tscn").instantiate() as Room
	check(previous.get_node("HUD").next_room == "res://rooms/checkerboard_sacristy.tscn", "Lantern Bride links to Level 3")
	previous.free()
	var room := load("res://rooms/checkerboard_sacristy.tscn").instantiate() as Room
	var watch := room.get_node("HiddenWatch")
	watch.save_path = "user://sacristy_test_watch.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(watch.save_path))
	var old := ConfigFile.new()
	old.set_value("watches", "lantern_bride", true)
	old.save(watch.save_path)
	add_child(room)
	var p := room.get_node("Player") as Player
	var stone := room.get_node("HeavyBlock") as CharacterBody2D
	var crate := room.get_node("Crate") as Crate
	var plate := room.get_node("Plate") as PressurePlate
	var far_plate := room.get_node("FarPlate") as PressurePlate
	var bridge := room.get_node("DarkBridge") as PhaseBlock
	var shelf := room.get_node("PaleShelf") as PhaseBlock
	var gate := room.get_node("Gate") as Gate
	await frames(30)
	check(p.is_on_floor() and stone.is_on_floor() and absf(stone.position.y - 340.0) < 3.0, "stone waits on the pale shelf")
	check(absf(crate.position.y - 391.0) < 4.0, "crate waits on the counter")
	check(shelf.is_solid() and not bridge.is_solid() and not gate.is_open, "only the pale shelf is real at first")
	check(not stone.is_in_group("hook_target") and not stone.is_in_group("carryable"), "stone push only")
	check(not room.can_recall(), "nothing to recall at the start")
	room._on_exit()
	check(not room.is_solved, "cannot bypass gate condition")
	# Without a weight there is no way over: the widest running jump falls short.
	await go(p, 742.0)
	await hop(p, 1, 60)
	await frames(90)
	check(p.position.x < 200.0, "the bare pit cannot be jumped")
	# Her own weight frees the stone, and leaving drops it.
	await go(p, 330.0)
	await frames(70)
	check(plate.pressed and bridge.is_solid() and not shelf.is_solid(), "standing on the plate swaps the floors")
	check(absf(stone.position.y - 620.0) < 3.0 and stone.is_on_floor(), "the bridge catches the stone")
	await go(p, 440.0)
	await frames(120)
	check(stone.position.distance_to(Vector2(910, 340)) < 4.0 and not bridge.is_solid(), "leaving loses the stone, and it returns to the shelf")
	# The crate stands in for her.
	await go(p, 300.0)
	await face(p, -1)
	await tap("hook")
	await frames(90)
	await grab(p, crate)
	check(p.carried == crate, "hook brings the crate down from the counter")
	await go(p, 286.0 if p.position.x > 286.0 else 280.0)
	await face(p, 1)
	await tap_hold("hand", 50)
	await frames(60)
	print("crate ", crate.position, " player ", p.position)
	await go(p, 460.0, true)
	await frames(60)
	check(plate.pressed and not p.carried and absf(crate.position.x - 330.0) < 64.0, "the crate holds the plate")
	check(stone.is_on_floor() and absf(stone.position.y - 620.0) < 3.0, "the stone rests on the bridge without her")
	check(room.can_recall(), "the seal offers a retry")
	# A mistake never needs the menu: a moon orb sends both weights home.
	await go(p, 640.0)
	await face(p, 1)
	await tap("spell")
	await frames(150)
	check(stone.position.distance_to(Vector2(910, 340)) < 4.0 and crate.position.distance_to(Vector2(240, 391)) < 4.0 and not bridge.is_solid(), "a cast at the seal sends both weights home")
	stone.position = Vector2(330, 620)
	await frames(20)
	room.recall_weights()
	await frames(60)
	check(stone.position.distance_to(Vector2(910, 340)) < 4.0 and shelf.is_solid(), "a stone on the plate is recalled too")
	crate.position = Vector2(336, 598)
	await frames(90)
	check(bridge.is_solid() and absf(stone.position.y - 620.0) < 3.0, "the retry behaves like the first try")
	# Over the stone, then push it home from the far side.
	await go(p, 840.0)
	await hop(p, 1, 60)
	check(p.position.x > stone.position.x + 40.0 and p.is_on_floor(), "she can hop the stone on the bridge")
	Input.action_press("move_left")
	for i in 700:
		await frames(1)
		if stone.position.x < 480.0:
			break
	Input.action_release("move_left")
	print("stone ", stone.position, " player ", p.position)
	check(stone.position.x < 482.0 and stone.is_on_floor(), "real input pushes the stone back to the first bank")
	# Swap the weights: the stone shoulders the crate off the plate or she lifts it.
	Input.action_press("move_left")
	for i in 300:
		await frames(1)
		if stone.position.x < 335.0:
			break
	Input.action_release("move_left")
	await frames(20)
	print("swap: stone ", stone.position, " crate ", crate.position, " pressed ", plate.pressed)
	check(plate.pressed and absf(stone.position.x - 330.0) < 40.0, "the stone holds the plate")
	await hop(p, -1, 50)
	await frames(20)
	print("fetch: player ", p.position, " crate ", crate.position, " stone ", stone.position)
	await tap("hook")
	await frames(90)
	await grab(p, crate)
	check(p.carried == crate, "the crate is free again")
	print("carry ", p.position, " crate ", crate.position)
	await finish_with_crate(p, stone, crate, room, far_plate)
	check(far_plate.pressed and gate.is_open and plate.pressed, "crate on the far plate opens the gate")
	await go(p, 1165.0)
	check(not watch.revealed, "watch stays secret on the plain route")
	# Optional secret: a stone on the far bank uncovers the watch overhead.
	stone.position = Vector2(1165, 620)
	await frames(4)
	check(watch.revealed and not watch.collected, "stone on the far bank reveals the watch")
	p.global_position = Vector2(1165, 550)
	await frames(6)
	await tap_hold("jump", 40)
	await frames(30)
	check(watch.collected and room.watch_count() == "1/1", "a jump from the stone takes the watch")
	p.global_position = Vector2(1430, 620)
	await frames(6)
	var saved := ConfigFile.new()
	check(saved.load(watch.save_path) == OK and saved.get_value("watches", "checkerboard_sacristy", false) and saved.get_value("watches", "lantern_bride", false), "watch saves without erasing earlier room")
	Input.action_press("move_right")
	for i in 160:
		await frames(1)
		if room.is_solved:
			break
	Input.action_release("move_right")
	check(room.is_solved, "real exit solves Level 3")
	check(room.get_node("HUD")._transitioning and not room.get_node("HUD").reward.visible, "automatic progression without a prompt")
	room.queue_free()
	await frames(2)
	var replay := load("res://rooms/checkerboard_sacristy.tscn").instantiate() as Room
	replay.get_node("HiddenWatch").save_path = "user://sacristy_test_watch.cfg"
	add_child(replay)
	await frames(10)
	check(replay.get_node("PaleShelf").is_solid() and not replay.get_node("DarkBridge").is_solid() and not replay.get_node("Gate").is_open, "replay resets mechanism")
	check(replay.get_node("HiddenWatch").collected, "replay keeps watch")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://sacristy_test_watch.cfg"))
	# Regression: an active persistent veil note must also be retired on exit.
	preload("res://ui/menu_feedback.gd").play_note(self,"veil")
	check(Controls.get_node_or_null("MenuVeilSound") is AudioStreamPlayer,"persistent menu audio exists outside fixture")
	print("RESULT %d failures" % failures)
	await preload("res://tests/test_shutdown.gd").finish(self, failures)
