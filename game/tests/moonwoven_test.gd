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
func walk_to(p: Player,x: float) -> void:
	var action := "move_right" if x>p.position.x else "move_left"
	Input.action_press(action)
	for i in 900:
		await frames(1)
		if (p.position.x>=x if action=="move_right" else p.position.x<=x):
			break
	Input.action_release(action)
	await frames(15)
func cast() -> void:
	Input.action_press("spell")
	await frames(2)
	Input.action_release("spell")
	await frames(90)
func _run() -> void:
	var room := load("res://rooms/moonwoven_passage.tscn").instantiate() as Room
	add_child(room)
	var p := room.get_node("Player") as Player
	var rune := room.get_node("RuneOne")
	var bridge := room.get_node("BridgeOne")
	await frames(15)
	check(p.is_on_floor() and not bridge.active and bridge._shape.disabled,"starts grounded with real missing bridge")
	await cast()
	check(not rune.active,"out-of-range projectile cannot unlock rune")
	await walk_to(p,700.0)
	var wall := Block.new()
	wall.position = Vector2(840,650)
	wall.size = Vector2(20,150)
	room.add_child(wall)
	await frames(3)
	await cast()
	check(not rune.active and not bridge.active,"solid wall blocks moonlight projectile")
	wall.queue_free()
	await frames(3)
	p.facing = -1
	await cast()
	check(not rune.active,"wrong-facing spell misses rune")
	p.facing = 1
	await cast()
	check(rune.active and bridge.active and not bridge._shape.disabled,"confirmed projectile contact creates real bridge collision")
	await frames(900)
	check(rune.active and bridge.active and not bridge._shape.disabled,"magic bridge never expires")
	await walk_to(p,1510.0)
	check(absf(p.position.y-800.0)<8.0 and p.position.x>1450.0,"player walks across materialized bridge")
	await walk_to(p,1560.0)
	await cast()
	check(room.get_node("RuneTwo").active and room.get_node("BridgeTwo").active,"second projectile completes another bridge")
	await walk_to(p,2270.0)
	check(absf(p.position.y-800.0)<8.0,"second bridge supports real traversal")
	await cast()
	check(room.get_node("RuneThree").active and room.get_node("Gate").is_open,"final rune opens real gate")
	await walk_to(p,2550.0)
	check(room.is_solved,"complete level by ordinary movement and spell input")
	print("RESULT %d failures" % failures)
	await preload("res://tests/test_shutdown.gd").finish(self,failures)
