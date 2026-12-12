extends Node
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
func tap(action: String) -> void:
	Input.action_press(action)
	await frames(2)
	Input.action_release(action)
func walk_to(p: Player,x: float) -> void:
	for i in 420:
		if absf(p.position.x-x)<12.0:
			break
		var action := "move_right" if p.position.x<x else "move_left"
		Input.action_press(action)
		await frames(1)
		Input.action_release(action)
	await frames(12)
func _run() -> void:
	for id in ["lucid_catapult_relay","lucid_reverse_relay"]:
		var room = load(StopwatchRecords.scene_path(id)).instantiate()
		add_child(room)
		var p := room.get_node("Player") as Player
		var first = room.get_node("FirstFlight")
		var second = room.get_node("SecondFlight")
		await frames(30)
		check(not first.powered and not second.powered,"launchers initially disabled "+id)
		await tap("conjure")
		await frames(330)
		check(room.latched and room.get_node("Launcher").launches==1,"actual weight powers traversal "+id)
		await frames(650)
		await walk_to(p,first.position.x)
		check(p.is_on_floor() and absf(p.position.x-first.position.x)<45.0,"walk to first launcher "+id)
		await tap("spell")
		await frames(85)
		print("first landing ",p.position)
		check(first.launches>0 and p.is_on_floor() and absf(p.position.y-390.0)<8.0,"first physical flight "+id)
		await walk_to(p,second.position.x)
		await tap("spell")
		await frames(85)
		print("second landing ",p.position)
		check(second.launches>0 and (room.is_solved or (p.is_on_floor() and absf(p.position.y-170.0)<8.0)),"second physical flight "+id)
		if not room.is_solved:
			var exit_x: float = room.get_node("Exit").position.x+40.0
			await walk_to(p,exit_x)
		check(room.is_solved,"actual exit "+id)
		room.queue_free()
		await frames(4)
	print("RESULT %d failures" % failures)
	await preload("res://tests/test_shutdown.gd").finish(self,failures)
