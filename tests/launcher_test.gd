extends Node
## The launch panels: the shove is given in the same tick as ever, and the
## pictures (pressed, thrown, settled) only follow it.
const MOTION := preload("res://props/launcher_motion.gd")
const PAINT := preload("res://art/launcher_paint.gd")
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
	var motion := MOTION.new()
	motion.update(0.016, false)
	check(motion.pose() == 1, "at rest the plate lies flat")
	for i in 30:
		motion.update(0.016, true)
	check(motion.pose() == 0, "a load presses it down")
	motion.fire()
	for i in 4:
		motion.update(0.016, true)
	check(motion.pose() >= 11, "it is thrown open within four frames")
	var lowest := PAINT.LAST_POSE
	for i in 90:
		motion.update(0.016, false)
		lowest = mini(lowest, motion.pose())
		if motion.pose() < 0 or motion.pose() > PAINT.LAST_POSE:
			check(false, "pose stays inside the sheet")
	check(lowest == 1 and motion.swing == 0.0, "and it settles flat again")
	check(motion.lamp(false).a < 0.3 and motion.lamp(true).a > 0.4, "lamps tell a live panel from a dead one")

	var room: Node = load("res://rooms/ancient_reliquary.tscn").instantiate()
	add_child(room)
	await frames(15)
	var player: Player = room.get_node("Player")
	var panel = load("res://props/moon_catapult.tscn").instantiate()
	panel.position = Vector2(480, 1216)
	room.add_child(panel)
	room.set_physics_process(false)
	room.set_process(false)
	panel.powered = true
	player.global_position = panel.global_position
	player.velocity = Vector2.ZERO
	await frames(20)
	player.moon_spell_cast.emit(player.global_position, 1)
	check(panel.launches == 1 and player.velocity == panel.launch_velocity, "she gets the whole launch velocity at once")
	check(panel.moonlight_target_position() == panel.global_position + Vector2(0, -66), "the lens is where the moon ray arrives")
	room.queue_free()
	await frames(3)

	room = load("res://rooms/prototypes/lucid_catapult_room.tscn").instantiate()
	add_child(room)
	await frames(20)
	var weight: LucidWeightCatapult = room.get_node("Launcher")
	check(weight.get_node("WeightDeck").frame == 0 and weight.get_node("ThrowDeck").has_node("Lamps"), "weight panel waits with its pad up and lamps on")
	var stone: RigidBody2D = load("res://props/conjured_moonstone.gd").new()
	stone.position = weight.position + Vector2(0, -23)
	room.add_child(stone)
	stone.hold_seconds = 0.0
	var highest := 0
	var launched := Vector2.ZERO
	for i in 150:
		await frames(1)
		if weight.launches == 1 and launched == Vector2.ZERO:
			launched = weight.cargo.linear_velocity
		highest = maxi(highest, weight.get_node("ThrowDeck").frame)
	check(weight.launches == 1 and launched.x > 400.0 and launched.y < -500.0, "a dropped stone launches the crate")
	check(weight.get_node("WeightDeck").frame == 1 and highest >= 11, "pad goes down, plate goes up")
	print("RESULT %d failures" % failures)
	await preload("res://tests/test_shutdown.gd").finish(self, failures)
