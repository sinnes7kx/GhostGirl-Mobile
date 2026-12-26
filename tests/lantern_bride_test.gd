extends Node
## Real room bodies, player, lantern, gate and HUD progression.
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
	var first := load("res://rooms/weighed_door.tscn").instantiate() as Room
	add_child(first)
	await frames(12)
	check(first.get_node("HallPainting").texture != null, "Level 1 painting imported")
	var hud := first.get_node("HUD")
	check(hud.next_room == "res://rooms/lantern_bride.tscn", "Level 1 links to Lantern Bride")
	var first_player := first.get_node("Player") as Player
	var first_crate := first.get_node("Crate") as Crate
	check(first_player.is_on_floor() and absf(first_player.position.x-120.0)<1.0,"Level 1 starts at actual spawn")
	check(first.get_node("Crate/PaintedCrate") is Sprite2D and first.get_node("Gate/Bars") is Sprite2D,"Level 1 has editable painted puzzle sprites")
	var painted_bars := first.get_node("Gate/Bars") as Sprite2D
	check(is_equal_approx(painted_bars.scale.x,painted_bars.scale.y),"gate art retains original proportions")
	Input.action_press("move_right")
	for i in 70:
		if first_player.position.x>=215.0:
			break
		await frames(1)
	Input.action_release("move_right")
	await frames(12)
	check(first_player.candidate == first_crate, "Level 1 crate target is reachable")
	Input.action_press("hook")
	await frames(1)
	Input.action_release("hook")
	await frames(65)
	check(first_player.carried == first_crate, "Level 1 hook pulls crate")
	Input.action_press("move_right")
	for i in 200:
		if first_player.global_position.x >= 735.0:
			break
		await frames(1)
	Input.action_release("move_right")
	await frames(30)
	Input.action_press("hand")
	await frames(2)
	Input.action_release("hand")
	await frames(150)
	check(first.get_node("Gate").is_open, "Level 1 crate still opens gate")
	var bank_spot := first_player.global_position
	first_player.global_position = first.get_node("Gate").global_position+Vector2(-60,-1)
	await frames(60)
	check(not painted_bars.visible and first.get_node("Plate/ContactLight").self_modulate.a>0.1,"actual plate contact animates textured gate and receiver light")
	first_player.global_position = bank_spot
	first_player.velocity = Vector2.ZERO
	await frames(20)
	await frames(5)
	Input.action_press("hook")
	await frames(1)
	Input.action_release("hook")
	Input.action_press("move_right")
	var first_released := false
	for i in 400:
		await frames(1)
		if not first_released and first_player.hook_state == Player.Hook.SWINGING and first_player.global_position.x > 960.0 and first_player.velocity.x > 0.0:
			Input.action_press("jump")
			await frames(1)
			Input.action_release("jump")
			first_released = true
		if first.is_solved:
			break
	Input.action_release("move_right")
	check(first_released and first.is_solved, "Level 1 real swing and exit still solve")
	check(hud._transitioning and not hud.reward.visible and not hud.touch.visible, "completion uses automatic progression rather than reward roll")
	first.queue_free()
	await frames(2)
	var room := load("res://rooms/lantern_bride.tscn").instantiate() as Room
	var watch := room.get_node("HiddenWatch")
	watch.save_path = "user://lantern_test_watch.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(watch.save_path))
	add_child(room)
	var player := room.get_node("Player") as Player
	var lantern := room.get_node("Crate") as Crate
	var gate := room.get_node("Gate") as Gate
	await frames(20)
	check(player.is_on_floor() and not gate.is_open, "starts on floor with unlit exit")
	check(not watch.revealed and not watch.collected, "watch hidden without lantern")
	room._on_exit()
	check(not room.is_solved, "cannot complete without light")
	# Reproduce the reported overshoot into the sealed exit.
	lantern.global_position = Vector2(1560,598)
	PhysicsServer2D.body_set_state(lantern.get_rid(), PhysicsServer2D.BODY_STATE_TRANSFORM, Transform2D(0.0, lantern.global_position))
	await frames(12)
	check(lantern.global_position.x < gate.global_position.x - 50 and not gate.is_open, "overshot lantern returns to accessible side without solving")
	player.global_position = Vector2(1440,620)
	player.facing = -1
	await frames(12)
	check(player.candidate == lantern, "recovered lantern is hook reachable from exit bank")
	lantern.global_position = Vector2(365,598)
	PhysicsServer2D.body_set_state(lantern.get_rid(), PhysicsServer2D.BODY_STATE_TRANSFORM, Transform2D(0.0, lantern.global_position))
	lantern.linear_velocity = Vector2.ZERO
	player.global_position = Vector2(315,620)
	player.velocity = Vector2.ZERO
	await frames(5)
	Input.action_press("hand")
	await frames(2)
	Input.action_release("hand")
	await frames(50)
	check(player.carried == lantern and lantern.freeze, "hand picks up real lantern")
	player.global_position = Vector2(145,620)
	await frames(8)
	check(watch.collected and room.call("watch_count") == "1/1", "optional hidden watch collects in lantern light")
	var saved := ConfigFile.new()
	check(saved.load(watch.save_path) == OK and saved.get_value("watches", "lantern_bride", false), "watch persisted")
	player.global_position = Vector2(315,620)
	await frames(5)
	Input.action_press("move_right")
	for i in 150:
		if player.global_position.x >= 735.0:
			break
		await frames(1)
	Input.action_release("move_right")
	await frames(30)
	check(player.global_position.x >= 710.0 and player.is_on_floor(), "carry to near bank")
	Input.action_press("hand")
	await frames(2)
	Input.action_release("hand")
	await frames(150)
	print("lantern landing ", lantern.global_position)
	check(player.carried == null and gate.is_open, "real throw lights receiver and opens gate")
	if gate.is_open:
		player.facing = 1
		await frames(5)
		check(player.candidate is HookRing, "ring targets from pit edge")
		Input.action_press("hook")
		await frames(1)
		Input.action_release("hook")
		Input.action_press("move_right")
		var released := false
		for i in 400:
			await frames(1)
			if not released and player.hook_state == Player.Hook.SWINGING and player.global_position.x > 960.0 and player.velocity.x > 0.0:
				Input.action_press("jump")
				await frames(1)
				Input.action_release("jump")
				released = true
			if room.is_solved:
				break
		Input.action_release("move_right")
		check(released, "real ring swing and release")
		check(room.is_solved, "Lantern Bride solved through actual exit")
	else:
		check(false, "swing skipped after failed throw")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(watch.save_path))
	# Fixed-FPS headless tests run much faster than the real audio mixer.
	# Stop active streams and remove the room before process shutdown, then
	# allow the mixer to retire its playback references.
	player._hook_audio.stop_all()
	var stopped := true
	for voice: AudioStreamPlayer2D in player._hook_audio._voices.values():
		stopped = stopped and not voice.playing
	check(stopped, "all chain voices stopped at room teardown")
	room.queue_free()
	for i in 12:
		await get_tree().process_frame
		OS.delay_msec(10)
	check(not is_instance_valid(room), "completed room released before shutdown")
	print("RESULT %d failures" % failures)
	await preload("res://tests/test_shutdown.gd").finish(self, failures)
