extends Node
## Real scene, physical lift, spell inputs, reflected ray path and exit gate.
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
func cast_at(p: Player, at: Vector2, facing: int) -> void:
	p.global_position = at
	p.velocity = Vector2.ZERO
	p.facing = facing
	await frames(12)
	Input.action_press("spell")
	await frames(2)
	Input.action_release("spell")
	await frames(60)
func walk_to(p: Player, target: float, limit: int = 1200) -> void:
	var action := "move_right" if target > p.global_position.x else "move_left"
	Input.action_press(action)
	for i in limit:
		await frames(1)
		if (p.global_position.x >= target if action == "move_right" else p.global_position.x <= target):
			break
	Input.action_release(action)
	await frames(15)

func _run() -> void:
	var room := load("res://rooms/hall_of_reflections.tscn").instantiate() as Room
	add_child(room)
	var p := room.get_node("Player") as Player
	var lift := room.get_node("EntryLift") as MoonLift
	var gate := room.get_node("Gate") as Gate
	await frames(15)
	check(room.bounds.size == Vector2i(4200,3000) and p.is_on_floor(), "large four-floor chamber starts grounded")
	check(not room.first_powered and not gate.is_open, "initial beam misses both receivers")
	var materials: Array[Texture2D] = room.get_node("Architecture")._materials
	var all_loaded := materials.size()==3
	for material in materials:
		all_loaded = all_loaded and material!=null and material.get_size()==Vector2(256,256)
	check(all_loaded,"three original raster architecture materials imported")
	check(room.get_node("Architecture")._stone!=null and room.get_node("Architecture")._lantern!=null,"painted floor and lantern textures imported")
	room._on_exit()
	check(not room.is_solved, "unpowered exit cannot complete room")
	await cast_at(p, Vector2(200,2600), 1)
	check(room.orientations == [-1,1,1,-1], "remote spell cannot turn mirrors")
	# Board using movement and jump, without relocating to another floor.
	await walk_to(p, 355.0)
	Input.action_press("jump")
	Input.action_press("move_right")
	await frames(10)
	Input.action_release("jump")
	Input.action_release("move_right")
	await frames(300)
	check(lift.phase >= 0.99 and absf(p.global_position.y-1900.0) < 12.0, "entry lift carries actual player to lower gallery")
	await walk_to(p, 1060.0)
	check(absf(p.global_position.y - 1900.0) < 6.0 and p.global_position.x > 970.0, "walk across beam-transparent optical grille without falling")
	# The main circuit still checks real spell input, including optical occlusion.
	await cast_at(p, Vector2(3030,500), 1)
	check(room.orientations[0] == 1 and room.first_powered and room.active_receiver == 0, "crown reflection powers first receiver")
	check(room.get_node("GalleryGate").is_open and room.get_node("PrismGate").is_open, "first receiver opens middle gate and prism alcove")
	await cast_at(p, Vector2(3030,1200), 1)
	check(room.orientations[1] == -1 and not room.sanctuary_powered, "second mirror redirects beam west")
	await cast_at(p, Vector2(780,1200), 1)
	check(room.orientations[2] == -1 and not room.sanctuary_powered, "third mirror redirects beam down")
	await cast_at(p, Vector2(780,1900), 1)
	check(room.orientations[3] == 1 and room.active_receiver == 1 and not room.sanctuary_powered and not gate.is_open, "unfiltered fourth reflection cannot open sanctuary")
	check(room.beam.size() == 6, "real four-bounce light circuit through walkable grilles")
	var prism := room.get_node("MoonPrism") as Crate
	# Inject a lost-object position only to exercise the recovery mechanism.
	var lost := Vector2(3400,2578)
	prism.global_position = lost
	PhysicsServer2D.body_set_state(prism.get_rid(),PhysicsServer2D.BODY_STATE_TRANSFORM,Transform2D(0.0,lost))
	await frames(65)
	check(prism.global_position.distance_to(Vector2(3450,1878)) < 12.0 and not room._prism_recovering, "lost prism returns to its accessible alcove")
	# The actual carry and set-down inputs must transport the physical prism.
	p.global_position = Vector2(3395,1900)
	p.velocity = Vector2.ZERO
	await frames(12)
	Input.action_press("hand")
	await frames(2)
	Input.action_release("hand")
	await frames(55)
	check(p.carried == prism and not room.prism_transmitting, "actual hand pickup carries crystal without charging receiver")
	await walk_to(p,2494.0)
	check(p.carried == prism and absf(p.global_position.y-1900.0)<8.0, "walk carries crystal across lower gallery")
	Input.action_press("hand")
	await frames(65)
	Input.action_release("hand")
	await frames(65)
	check(p.carried == null and room.prism_transmitting and room.sanctuary_powered and gate.is_open, "settled crystal filters real beam and opens sanctuary")
	await cast_at(p, Vector2(400,1900), 1)
	await frames(240)
	check(lift.phase < 0.01 and p.global_position.y > 2500.0, "cast on upper lift deck returns rider to sanctuary")
	await frames(90)
	check(lift.phase < 0.01, "returned lift stays docked until player leaves or requests ascent")
	await cast_at(p, Vector2(540,1900), -1)
	await frames(220)
	check(lift.phase > 0.99 and absf(p.global_position.y - 1900.0) < 6.0, "upper landing can recall empty lift from below")
	p.global_position = Vector2(4100,2600)
	p.velocity = Vector2.ZERO
	await frames(20)
	check(room.is_solved, "actual exit completes reflected circuit")
	print("RESULT %d failures" % failures)
	await preload("res://tests/test_shutdown.gd").finish(self, failures)
