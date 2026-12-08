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
	var block := room.get_node("HeavyBlock") as CharacterBody2D
	var gate := room.get_node("Gate") as Gate
	await frames(12)
	check(p.is_on_floor() and block.is_on_floor(), "player and stone stand on floor")
	check(not gate.is_open and not room.mechanism_latched, "exit locked before stone")
	check(block.is_in_group("heavy") and not block.is_in_group("hook_target") and not block.is_in_group("carryable"), "stone push only")
	room._on_exit()
	check(not room.is_solved, "cannot bypass gate condition")
	var intact := true
	for i in 6:
		intact = intact and not room.get_node("Tile%d" % i)._shape.disabled
	check(intact, "bridge collision exists at start")
	Input.action_press("move_right")
	for i in 260:
		await frames(1)
		if room.mechanism_latched:
			break
	Input.action_release("move_right")
	print("p ",p.position," stone ",block.position)
	check(room.mechanism_latched and gate.is_open and block.latched, "real input pushes stone and latches gate")
	await frames(100)
	var gone := true
	for i in 6:
		var tile := room.get_node("Tile%d" % i)
		gone = gone and tile.fallen and tile._shape.disabled and tile._sprite.modulate.a < 0.01
	check(gone, "six independently falling tiles lose collision and fade")
	var locked_x := block.position.x
	Input.action_press("move_right")
	await frames(8)
	Input.action_release("move_right")
	check(is_equal_approx(locked_x, block.position.x), "latched stone stays put")
	# Jump across the block; stop near the bank before firing.
	Input.action_press("jump")
	Input.action_press("move_right")
	for i in 80:
		await frames(1)
		if p.position.x >= 715.0:
			break
	Input.action_release("move_right")
	Input.action_release("jump")
	await frames(35)
	print("bank ",p.position, " floor ",p.is_on_floor(), " candidate ", p.candidate)
	check(p.is_on_floor() and p.position.x > block.position.x+35 and p.position.x < 760, "jump over stone reaches near bank")
	check(p.candidate is HookRing, "ring target reachable")
	Input.action_press("hook")
	await frames(1)
	Input.action_release("hook")
	Input.action_press("move_right")
	var released := false
	for i in 400:
		await frames(1)
		if not released and p.hook_state == Player.Hook.SWINGING and p.position.x > 960 and p.velocity.x > 0:
			Input.action_press("jump")
			await frames(1)
			Input.action_release("jump")
			released = true
		if p.position.x >= 1160:
			break
	Input.action_release("move_right")
	await frames(50)
	print("far bank ",p.position)
	check(released and p.position.x > 1060 and p.is_on_floor(), "real swing crosses collapsed bridge")
	# Watch is optional; move within pickup radius if landing overshot it.
	p.global_position = Vector2(1175,620)
	p.velocity = Vector2.ZERO
	await frames(6)
	check(watch.collected and room.watch_count() == "1/1", "watch revealed and collected after activation")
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
	check(not replay.mechanism_latched and not replay.get_node("Tile0").fallen and not replay.get_node("Gate").is_open, "replay resets mechanism")
	check(replay.get_node("HiddenWatch").collected, "replay keeps watch")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://sacristy_test_watch.cfg"))
	# Regression: an active persistent veil note must also be retired on exit.
	preload("res://ui/menu_feedback.gd").play_note(self,"veil")
	check(Controls.get_node_or_null("MenuVeilSound") is AudioStreamPlayer,"persistent menu audio exists outside fixture")
	print("RESULT %d failures" % failures)
	await preload("res://tests/test_shutdown.gd").finish(self, failures)
