extends Node
## Plays The Amethyst Well with real input, then checks the crystal's edge cases.
## With a window (not --headless) and `-- --shots=<folder>` it also saves pictures.
const ROOM := "res://rooms/prototypes/amethyst_well.tscn"
const OPS := preload("res://kit/kit_ops.gd")
var failures := 0
var shots := ""

func _ready() -> void:
	for word in OS.get_cmdline_user_args():
		if word.begins_with("--shots="):
			shots = word.trim_prefix("--shots=")
	_run.call_deferred()

func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1

func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func shot(title: String) -> void:
	if shots.is_empty() or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(shots.path_join(title + ".png"))

func tap(action: String, held := 2) -> void:
	Input.action_press(action)
	await frames(held)
	Input.action_release(action)

func walk_to(p: Player, x: float, limit := 600) -> void:
	var right := x > p.position.x
	var action := "move_right" if right else "move_left"
	Input.action_press(action)
	for i in limit:
		await frames(1)
		if (p.position.x >= x) if right else (p.position.x <= x):
			break
	Input.action_release(action)
	await frames(15)

func put(body: RigidBody2D, at: Vector2) -> void:
	PhysicsServer2D.body_set_state(body.get_rid(), PhysicsServer2D.BODY_STATE_TRANSFORM, Transform2D(0.0, at))
	body.global_position = at
	body.linear_velocity = Vector2.ZERO
	body.sleeping = false

func cast(p: Player, way: int) -> void:
	p.facing = way
	await tap("spell")

func _run() -> void:
	await _play_room()
	await _recovery()
	await _kit()
	print("RESULT %d failures" % failures)
	await preload("res://tests/test_shutdown.gd").finish(self, failures)

func _play_room() -> void:
	var room := (load(ROOM) as PackedScene).instantiate() as KitChamber
	add_child(room)
	var p := room.get_node("Player") as Player
	var hanging := room.get_node("HangingCrystal") as MoonCrystal
	var gallery := room.get_node("GalleryCrystal") as MoonCrystal
	var lift := room.get_node("Elevator") as KitElevator
	var gate := room.get_node("Gate") as Gate
	var plate := room.get_node("LiftPlate") as PressurePlate
	var well := room.get_node("WellPlate") as PressurePlate
	await frames(30)
	var weight := hanging.held as Crate
	check(p.is_on_floor() and not lift.powered and not gate.is_open, "the room starts still and shut")
	check(weight != null and not weight.is_in_group("carryable") and not weight.is_in_group("hook_target") and not weight.is_in_group("heavy"), "frozen, the weight is neither carried, hooked nor heavy")
	await shot("1_start")
	await cast(p, 1)
	await frames(8)
	check(not hanging.is_broken, "it waits for the moonlight to arrive")
	for i in 60:
		await frames(1)
		if hanging.is_broken:
			break
	check(hanging.is_broken and hanging.is_powered(), "a real spell shatters the hanging crystal")
	check(hanging.collision_layer == 0, "broken, it bars nothing")
	await frames(9)
	await shot("2_shatter")
	await frames(80)
	check(weight.get_parent() == room and absf(weight.position.y - 746.0) < 4.0, "the weight falls to the floor below (y %d)" % int(weight.position.y))
	await walk_to(p, weight.position.x - 50.0)
	await tap("hand")
	await frames(60)
	check(p.carried == weight, "she picks it up with the hand")
	await shot("3_carry")
	await walk_to(p, 470.0)
	p.facing = -1
	await tap("hand", 40)
	await frames(70)
	if not plate.pressed:
		print("  weight at ", weight.position)
	check(plate.pressed and lift.powered, "set down on the plate, it wakes the elevator")
	await walk_to(p, 160.0)
	for i in 420:
		await frames(1)
		if p.position.y < 392.0 and p.is_on_floor() and lift.phase > 0.99:
			break
	check(p.position.y < 392.0, "she rides up to the gallery (y %d)" % int(p.position.y))
	await walk_to(p, 900.0, 260)
	check(p.position.x < 780.0, "the crystal bars the gallery (x %d)" % int(p.position.x))
	await tap("hand")
	await frames(40)
	check(p.carried == null and not gallery.is_broken, "her hand does not reach what is frozen")
	await shot("4_gallery")
	await cast(p, 1)
	await frames(100)
	var second := gallery.held as Crate
	check(gallery.is_broken and second.get_parent() == room, "close by, the spell breaks it too")
	await walk_to(p, second.position.x - 45.0)
	await tap("hand")
	await frames(60)
	check(p.carried == second, "the second weight is hers")
	await walk_to(p, 1138.0)
	p.facing = 1
	await tap("hand", 40)
	await frames(50)
	for i in 3:
		if second.position.y < 400.0:  # set down on the brink: a throw sends it on
			await tap("hand")
			await frames(60)
			p.facing = 1
			await tap("hand")
			await frames(90)
	await frames(60)
	print("  second weight at ", second.position)
	check(well.pressed and gate.is_open, "dropped down the well, it opens the gate upstairs")
	await shot("5_gate")
	await walk_to(p, 1120.0)
	Input.action_press("move_right")
	await frames(4)
	await tap("jump", 20)
	for i in 300:
		await frames(1)
		if room.is_solved:
			break
	Input.action_release("move_right")
	check(room.is_solved and not room.off_route, "over the well and out through the gate")
	await frames(20)
	room.queue_free()
	await frames(3)

func _recovery() -> void:
	var room := (load(ROOM) as PackedScene).instantiate() as KitChamber
	add_child(room)
	var p := room.get_node("Player") as Player
	var hanging := room.get_node("HangingCrystal") as MoonCrystal
	var wall := room.get_node("WellCrystal") as MoonCrystal
	await frames(20)
	check(not hanging.is_broken and hanging.held.get_parent() == hanging and not wall.is_broken and not (room.get_node("Gate") as Gate).is_open, "a retry freezes everything again")
	await cast(p, 1)
	await frames(150)
	var weight := hanging.held as Crate
	check(hanging.is_broken and not hanging.can_receive_moonlight(), "lying where it fell, there is nothing to call back")
	put(weight, Vector2(1232, 340))
	await frames(60)
	check(hanging.can_receive_moonlight(), "carried off, the root offers to call it back")
	await walk_to(p, 250.0)
	await cast(p, 1)
	await frames(150)
	check(absf(weight.position.x - 800.0) < 20.0 and weight.position.y > 730.0, "a spell on the root brings back a weight shut in the well " + str(weight.position))
	put(weight, Vector2(720, 1010))
	await frames(120)
	check(absf(weight.position.x - 800.0) < 20.0 and weight.position.y > 730.0 and weight.position.y < 760.0, "a weight lost in a pit returns by itself " + str(weight.position))
	await walk_to(p, weight.position.x - 45.0)
	await tap("hand")
	await frames(60)
	check(p.carried == weight and not hanging.can_receive_moonlight(), "it is not torn out of her hands")
	p.respawn()
	await frames(150)
	check(p.carried == null and absf(weight.position.x - 800.0) < 20.0, "if she falls with it, it goes home and she starts again")
	# She falls into the well: the crystal at the foot of it is her way out.
	p.global_position = Vector2(1200, 768)
	p.velocity = Vector2.ZERO
	await frames(15)
	await walk_to(p, 1000.0, 90)
	check(p.position.x > 1104.0, "the crystal wall closes the foot of the well (x %d)" % int(p.position.x))
	await cast(p, -1)
	await frames(100)
	check(wall.is_broken and not wall.can_receive_moonlight(), "from inside, her spell opens it for good")
	await walk_to(p, 960.0)
	check(p.position.x <= 960.0, "and she walks out")
	room.queue_free()
	await frames(3)

func _kit() -> void:
	var room := load("res://templates/chamber_template.tscn").instantiate() as KitChamber
	var crystal := (load("res://kit/moon_crystal.tscn") as PackedScene).instantiate() as MoonCrystal
	crystal.position = Vector2(640, 640)
	crystal.size = Vector2(192, 320)
	room.add_child(crystal)
	var gate := (load("res://kit/gate.tscn") as PackedScene).instantiate() as Gate
	gate.position = Vector2(960, 640)
	room.add_child(gate)
	var wire := (load(OPS.WIRE) as PackedScene).instantiate()
	wire.set("inputs", OPS.paths_from(room, [crystal]))
	wire.set("outputs", OPS.paths_from(room, [gate]))
	room.add_child(wire)
	add_child(room)
	check(OPS.is_source(crystal) and OPS.resized(crystal, 1, 1) == ["size", Vector2(192, 384)], "the dock can wire and resize it")
	check(crystal.find_children("*", "CollisionShape2D", false, false).size() == 1 and not (crystal.get_node("EditorPreview") as Node2D).visible, "one collision shape, no editor guide in play")
	var p := room.get_node("Player") as Player
	await frames(20)
	p.global_position = Vector2(300, 640)
	await frames(10)
	var orb := preload("res://player/moon_orb_effect.gd").new()
	orb.aim_axis = Vector2.RIGHT
	room.add_child(orb)
	orb.global_position = Vector2(300, 360)
	await frames(80)
	check(crystal.is_broken, "a tall crystal can be struck near its tip")
	await frames(20)
	check(gate.is_open, "breaking it drives a machine through a wire")
	check(crystal.has_node("Shatter") and (crystal.get_node("Shatter") as AudioStreamPlayer2D).stream.get_length() > 1.0, "it is heard to break")
	room.queue_free()
	await frames(3)
