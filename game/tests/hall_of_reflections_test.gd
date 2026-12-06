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
func _run() -> void:
	var room := load("res://rooms/hall_of_reflections.tscn").instantiate() as Room
	add_child(room)
	var p := room.get_node("Player") as Player
	var lift := room.get_node("EntryLift") as MoonLift
	var gate := room.get_node("Gate") as Gate
	await frames(15)
	check(room.bounds.size == Vector2i(4200,3000) and p.is_on_floor(), "large four-floor chamber starts grounded")
	check(not room.first_powered and not gate.is_open, "initial beam misses both receivers")
	room._on_exit()
	check(not room.is_solved, "unpowered exit cannot complete room")
	await cast_at(p, Vector2(200,2600), 1)
	check(room.orientations == [-1,1,1,-1], "remote spell cannot turn mirrors")
	p.global_position = Vector2(400,2550)
	p.velocity = Vector2.ZERO
	await frames(300)
	check(lift.phase >= 0.99 and absf(p.global_position.y-1900.0) < 12.0, "entry lift carries actual player to lower gallery")
	await cast_at(p, Vector2(3030,500), 1)
	check(room.orientations[0] == 1 and room.first_powered and room.active_receiver == 0, "crown reflection powers first receiver")
	check(room.get_node("GalleryGate").is_open, "first receiver opens middle gate")
	await cast_at(p, Vector2(3030,1200), 1)
	check(room.orientations[1] == -1 and not room.sanctuary_powered, "second mirror redirects beam west")
	await cast_at(p, Vector2(780,1200), 1)
	check(room.orientations[2] == -1 and not room.sanctuary_powered, "third mirror redirects beam down")
	await cast_at(p, Vector2(780,1900), 1)
	check(room.orientations[3] == 1 and room.sanctuary_powered and gate.is_open, "fourth reflection reaches sanctuary and opens exit")
	check(room.beam.size() == 6, "real four-bounce light circuit")
	p.global_position = Vector2(4100,2600)
	p.velocity = Vector2.ZERO
	await frames(20)
	check(room.is_solved, "actual exit completes reflected circuit")
	print("RESULT %d failures" % failures)
	await preload("res://tests/test_shutdown.gd").finish(self, failures)
