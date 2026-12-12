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
func cast() -> void:
	Input.action_press("spell")
	await frames(2)
	Input.action_release("spell")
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
	var room = load(StopwatchRecords.scene_path("ziggurat_serpent")).instantiate()
	add_child(room)
	var p := room.get_node("Player") as Player
	await frames(30)
	check(not room.latched and room.get_node("Launcher").can_receive_moonlight(),"loaded cradle and locked traversal")
	p.facing = -1
	await cast()
	await frames(90)
	check(room.get_node("Launcher").cargo_launches==0,"wrong direction leaves cargo loaded")
	p.facing = 1
	await cast()
	await frames(180)
	print("cargo landing ",room.get_node("Cargo").position)
	check(room.latched and room.get_node("Launcher").cargo_launches==1,"actual projectile launches cargo to socket")
	await walk_to(p,1060.0)
	await cast()
	await frames(85)
	check(p.is_on_floor() and absf(p.position.y-390.0)<8.0,"first traversal launch")
	await walk_to(p,1350.0)
	await cast()
	await frames(85)
	if not room.is_solved:
		await walk_to(p,1740.0)
	check(room.is_solved,"actual upper exit")
	room.queue_free()
	await frames(4)
	print("RESULT %d failures" % failures)
	await preload("res://tests/test_shutdown.gd").finish(self,failures)
