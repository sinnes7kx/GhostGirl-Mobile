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
	var root = load(StopwatchRecords.scene_path("lucid_root_flight")).instantiate()
	add_child(root)
	var p := root.get_node("Player") as Player
	await frames(30)
	check(not root.latched,"root circuit initially dark")
	await tap("conjure")
	await frames(75)
	check(root.latched and root.get_node("FirstFlight").powered,"stone interrupts beam and powers launchers")
	await frames(900)
	await walk_to(p,1060.0)
	await tap("spell")
	await frames(85)
	check(p.is_on_floor() and absf(p.position.y-390.0)<8.0,"root first flight lands")
	await walk_to(p,1350.0)
	await tap("spell")
	await frames(85)
	if not root.is_solved:
		await walk_to(p,1740.0)
	check(root.is_solved,"root exit reachable")
	root.queue_free()
	await frames(4)
	var heart = load(StopwatchRecords.scene_path("lucid_fungal_heart")).instantiate()
	add_child(heart)
	p = heart.get_node("Player") as Player
	await frames(30)
	await tap("conjure")
	await frames(330)
	check(heart.cargo_ready and not heart.latched,"cargo alone cannot power heart")
	await frames(650)
	await walk_to(p,1002.0)
	p.facing = 1
	await tap("conjure")
	await frames(75)
	check(heart.beam_ready and heart.latched,"second cast completes independent beam circuit")
	await frames(900)
	await walk_to(p,1060.0)
	await frames(85)
	check(heart.get_node("FirstFlight").bounces>0,"living spring launches player")
	if not heart.is_solved:
		await walk_to(p,1350.0)
		await tap("spell")
		await frames(85)
		if not heart.is_solved:
			await walk_to(p,1740.0)
	check(heart.is_solved,"heart exit reachable")
	heart.queue_free()
	await frames(4)
	print("RESULT %d failures" % failures)
	await preload("res://tests/test_shutdown.gd").finish(self,failures)
