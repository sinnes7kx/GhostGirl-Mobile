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
func summon() -> void:
	Input.action_press("conjure")
	await frames(2)
	Input.action_release("conjure")
func walk_exit(room: Room) -> void:
	Input.action_press("move_right")
	for i in 480:
		await frames(1)
		if room.is_solved:
			break
	Input.action_release("move_right")
	check(room.is_solved,"actual exit completes "+room.room_name)
func _run() -> void:
	var beam = preload("res://rooms/prototypes/lucid_beam_room.tscn").instantiate()
	add_child(beam)
	await frames(30)
	check(not beam.latched,"beam gate starts closed")
	await summon()
	await frames(75)
	check(beam.get_node("Beam").committed and beam.latched,"actual suspended stone interrupts beam")
	await frames(900)
	check(beam.get_node("Gate").is_open,"beam reward stays latched")
	await walk_exit(beam)
	beam.queue_free()
	await frames(5)
	var cat = preload("res://rooms/prototypes/lucid_catapult_room.tscn").instantiate()
	add_child(cat)
	await frames(30)
	check(not cat.latched,"catapult gate starts closed")
	await summon()
	await frames(330)
	check(cat.get_node("Launcher").launches==1,"physical falling weight launches cargo once")
	print("Cargo position: ",cat.get_node("Cargo").global_position)
	check(cat.latched and cat.get_node("Gate").is_open,"launched cargo actually presses target plate")
	await frames(650)
	await walk_exit(cat)
	cat.queue_free()
	await frames(3)
	print("RESULT %d failures" % failures)
	await preload("res://tests/test_shutdown.gd").finish(self,failures)
