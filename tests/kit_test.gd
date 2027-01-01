extends Node
## Plays the kit's sample chamber with real input, then checks the new pieces alone.
const OPS := preload("res://kit/kit_ops.gd")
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
	Input.action_press(action)
	await frames(2)
	Input.action_release(action)

func walk_to(p: Player, x: float, limit := 900) -> void:
	var right := x > p.position.x
	var action := "move_right" if right else "move_left"
	Input.action_press(action)
	for i in limit:
		await frames(1)
		if (p.position.x >= x) if right else (p.position.x <= x):
			break
	Input.action_release(action)
	await frames(15)

func _run() -> void:
	await _pieces_load()
	_operations()
	await _sample()
	await _mechanisms()
	print("RESULT %d failures" % failures)
	await preload("res://tests/test_shutdown.gd").finish(self, failures)

func _pieces_load() -> void:
	var room := load("res://templates/chamber_template.tscn").instantiate() as KitChamber
	add_child(room)
	var count := 0
	for file in DirAccess.get_files_at("res://kit"):
		if not file.ends_with(".tscn"):
			continue
		var piece := (load("res://kit/" + file) as PackedScene).instantiate() as Node2D
		if piece == null:
			check(false, file + " loads")
			continue
		piece.position = Vector2(640, 320)
		room.add_child(piece)
		await frames(2)
		var preview := piece.get_node_or_null("EditorPreview") as Node2D
		if preview != null and preview.visible:
			check(false, file + " hides its editor preview in play")
		piece.queue_free()
		await frames(1)
		count += 1
	check(count >= 40, "%d kit pieces run inside a chamber" % count)
	check(room.bounds == Rect2i(0, 0, 1280, 768), "the chamber takes its bounds from its tiles")
	var p := room.get_node("Player") as Player
	p.global_position = Vector2(200, 640)
	await frames(20)
	await walk_to(p, 1190.0)
	check(room.is_solved, "the starter chamber can be finished")
	room.queue_free()
	await frames(3)

func _operations() -> void:
	var root := Node2D.new()
	var plate := (load("res://kit/plate.tscn") as PackedScene).instantiate()
	var gate := (load("res://kit/gate.tscn") as PackedScene).instantiate()
	var lift := (load("res://kit/elevator.tscn") as PackedScene).instantiate()
	var block := (load("res://kit/floor.tscn") as PackedScene).instantiate()
	for node: Node in [plate, gate, block]:
		root.add_child(node)
	check(OPS.is_source(plate) and not OPS.is_target(plate) and OPS.is_target(gate) and OPS.is_target(lift) and not OPS.is_source(block), "connect knows switches from machines")
	check(OPS.resized(block, 0, 1) == ["size", Vector2(384, 128)] and OPS.resized(gate, 1, 1) == ["height", 256.0] and OPS.resized(lift, 1, 1) == ["rise_tiles", 5], "wider and taller move by a tile")
	var wire := (load(OPS.WIRE) as PackedScene).instantiate()
	wire.set("inputs", OPS.paths_from(root, [plate]))
	wire.set("outputs", OPS.paths_from(root, [gate]))
	root.add_child(wire)
	check(wire.get_node_or_null(wire.inputs[0]) == plate and OPS.wire_to(root, gate) == wire and OPS.wire_to(root, block) == null, "wires find their pieces")
	lift.free()
	root.free()

func _sample() -> void:
	var room := load("res://templates/chamber_example.tscn").instantiate() as KitChamber
	add_child(room)
	var p := room.get_node("Player") as Player
	var gate := room.get_node("Gate") as Gate
	var crate := room.get_node("Crate") as Crate
	var air := room.get_node("Updraft") as Updraft
	await frames(20)
	check(p.is_on_floor() and not gate.is_open and not air.powered, "sample starts closed and still")
	await walk_to(p, 740.0)
	check(p.candidate == room.get_node("Chandelier"), "the hook picks out the chandelier")
	await tap("hook")
	Input.action_press("move_right")
	var swung := false
	for i in 400:
		await frames(1)
		swung = swung or p.hook_state == Player.Hook.SWINGING
		if swung and p.position.x > 1040.0 and p.velocity.x > 60.0:
			break
	await tap("jump")
	for i in 120:
		await frames(1)
		if p.is_on_floor():
			break
	Input.action_release("move_right")
	await frames(10)
	check(swung and p.is_on_floor() and p.position.x > 1088.0, "she swings over the pit from the chandelier (x %d)" % int(p.position.x))
	# The crate is placed; throwing it is covered by the first room's own test.
	var goal := Vector2(23 * 64, 13 * 64 - 22)
	PhysicsServer2D.body_set_state(crate.get_rid(), PhysicsServer2D.BODY_STATE_TRANSFORM, Transform2D(0.0, goal))
	crate.global_position = goal
	await frames(40)
	check(gate.is_open, "a weight on the plate opens the gate through the wire")
	p.global_position = Vector2(1560, 832)
	await walk_to(p, 1760.0)
	check(p.position.x >= 1760.0, "she walks through the raised gate")
	p.facing = 1
	await tap("spell")
	await frames(90)
	check(air.powered, "a spell on the seal starts the updraft through its wire")
	await walk_to(p, 2030.0)
	await frames(200)
	check(p.position.y < 512.0 and p.position.y > 440.0, "she floats just above the high floor (y %d)" % int(p.position.y))
	await walk_to(p, 2660.0)
	check(room.is_solved, "she steps off the air and reaches the exit")
	room.queue_free()
	await frames(3)

func _mechanisms() -> void:
	var room := load("res://templates/chamber_template.tscn").instantiate() as KitChamber
	var p := room.get_node("Player") as Player
	var air := (load("res://kit/updraft.tscn") as PackedScene).instantiate() as Updraft
	air.position = Vector2(640, 640)
	room.add_child(air)
	var crate := (load("res://props/crate.tscn") as PackedScene).instantiate() as Crate
	crate.position = Vector2(640, 618)
	room.add_child(crate)
	var lift := (load("res://kit/elevator.tscn") as PackedScene).instantiate() as KitElevator
	lift.position = Vector2(300, 640)
	room.add_child(lift)
	add_child(room)
	await frames(240)
	check(absf(crate.position.y - (640.0 - 384.0 - 24.0 - 22.0)) < 16.0, "a crate floats at the top of the air (y %d)" % int(crate.position.y))
	air.set_powered(false)
	await frames(120)
	check(crate.position.y > 600.0, "it falls when the air stops")
	check(is_equal_approx(lift.upper_y, 384.0), "the elevator climbs its four tiles")
	p.global_position = Vector2(300, 630)
	await frames(330)
	check(p.position.y < 400.0, "she rides the elevator up (y %d)" % int(p.position.y))
	room.queue_free()
	await frames(3)
