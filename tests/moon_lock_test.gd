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
func move_to(p: Player, x: float, limit: int = 500) -> void:
	var action := "move_right" if x > p.position.x else "move_left"
	Input.action_press(action)
	for i in limit:
		await frames(1)
		if (p.position.x >= x if action == "move_right" else p.position.x <= x):
			break
	Input.action_release(action)
	await frames(12)
func cast() -> void:
	Input.action_press("spell")
	await frames(2)
	Input.action_release("spell")
	await frames(50)
func _run() -> void:
	var previous := load("res://rooms/second_hand.tscn").instantiate() as Room
	check(previous.get_node("HUD").next_room == "res://rooms/moon_lock.tscn", "Level 4 links to Level 5")
	previous.free()
	var room := load("res://rooms/moon_lock.tscn").instantiate() as Room
	var watch := room.get_node("HiddenWatch")
	watch.save_path = "user://moon_lock_test_watch.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(watch.save_path))
	add_child(room)
	var p := room.get_node("Player") as Player
	var lift := room.get_node("MoonLift") as MoonLift
	var ring := room.get_node("Ring") as HookRing
	var gate := room.get_node("Gate") as Gate
	await frames(15)
	check(p.is_on_floor() and absf(p.position.y-620)<3 and not ring.visible and not lift.powered, "start on middle floor; magic dormant")
	await cast()
	check(not room.lower_powered and not room.upper_powered, "remote cast does not activate either seal")
	room._on_exit()
	check(not room.is_solved, "cannot bypass circuit")
	await move_to(p, 585)
	await frames(90)
	print("lower pos ",p.position)
	check(p.is_on_floor() and absf(p.position.y-970)<4, "descended into lower reservoir by walking")
	p.facing = -1
	await cast()
	check(not room.lower_powered, "wrong-facing cast misses seal")
	p.facing = 1
	await cast()
	check(room.lower_powered and lift.powered and not ring.visible, "actual spell activates lower circuit only")
	await move_to(p, 200)
	check(watch.collected, "optional lower alcove watch collected by movement")
	await move_to(p, 920)
	print("board ",p.position," lift ",lift.position, " phase ",lift.phase)
	if not lift.has_rider():
		Input.action_press("jump")
		var board_action := "move_right" if p.position.x < 920 else "move_left"
		Input.action_press(board_action)
		for i in 45:
			await frames(1)
			if (p.position.x >= 920 if board_action == "move_right" else p.position.x <= 920):
				break
		Input.action_release(board_action)
		Input.action_release("jump")
	await frames(60)
	for i in 420:
		if lift.phase >= 0.999:
			break
		await frames(1)
	print("upper ",p.position," lift ",lift.position," phase ",lift.phase)
	check(lift.phase >= 0.999 and p.position.y < 440 and p.is_on_floor(), "real lift carries player to upper gallery")
	# The narrow lift leaves a gap to the gallery: run and jump it.
	Input.action_press("move_right")
	for i in 120:
		await frames(1)
		if p.position.x>lift.position.x+40.0:
			break
	Input.action_press("jump")
	for i in 120:
		await frames(1)
		if p.position.x>=1085.0:
			break
	Input.action_release("jump")
	Input.action_release("move_right")
	await frames(30)
	check(p.is_on_floor() and absf(p.position.y-430.0)<4.0,"jumps the gap to the upper gallery")
	print("upper seal from ",p.position)
	await cast()
	check(room.upper_powered and ring.visible, "actual second cast reveals hook ring")
	await frames(900)
	check(ring.visible and room.upper_powered, "revealed ring remains available after 15 seconds")
	await move_to(p,1150)
	await frames(2)
	check(p.candidate == ring, "revealed ring becomes normal hook target")
	Input.action_press("hook")
	await frames(2)
	Input.action_release("hook")
	Input.action_press("move_right")
	var released := false
	var tested_latch := false
	for i in 400:
		await frames(1)
		if not tested_latch and p.hook_state == Player.Hook.SWINGING:
			check(ring.visible, "permanently revealed ring remains visible while attached")
			tested_latch = true
		if not released and p.hook_state == Player.Hook.SWINGING and p.position.x > ring.position.x + 150.0 and p.velocity.x > 0:
			Input.action_press("jump")
			await frames(1)
			Input.action_release("jump")
			released = true
		if room.is_solved:
			break
	Input.action_release("move_right")
	print("exit ",p.position," released ",released," crossed ",room.crossed_with_hook)
	check(tested_latch, "permanent anchor latch exercised")
	check(released and room.crossed_with_hook and gate.is_open, "actual hook release reaches upper east bank and opens gate")
	check(room.is_solved, "actual exit completes room")
	room.queue_free()
	await frames(2)
	var replay := load("res://rooms/moon_lock.tscn").instantiate() as Room
	replay.get_node("HiddenWatch").save_path = "user://moon_lock_test_watch.cfg"
	add_child(replay)
	await frames(10)
	check(not replay.lower_powered and not replay.upper_powered and not replay.get_node("Ring").visible, "replay resets moon circuit")
	check(replay.get_node("HiddenWatch").collected, "watch persists on replay")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://moon_lock_test_watch.cfg"))
	print("RESULT %d failures" % failures)
	await preload("res://tests/test_shutdown.gd").finish(self, failures)
