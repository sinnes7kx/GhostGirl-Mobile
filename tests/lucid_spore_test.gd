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
func _run() -> void:
	var room = preload("res://rooms/prototypes/lucid_spore_room.tscn").instantiate()
	add_child(room)
	var p: Player = room.get_node("Player")
	await frames(30)
	check(p.is_on_floor() and not room.latched,"safe start")
	Input.action_press("conjure")
	await frames(2)
	Input.action_release("conjure")
	var stone := p.get("_conjured_stone") as RigidBody2D
	check(is_instance_valid(stone),"actual input summons stone")
	await frames(120)
	check(room.get_node("Mushroom").bounces==0,"suspension does not trigger mushroom")
	await frames(220)
	check(room.bounced_stone,"released stone physically contacts mushroom")
	if is_instance_valid(stone):
		print("Stone landing position: ",stone.global_position)
	check(room.latched and room.get_node("Gate").is_open,"bounced stone reaches pressure plate")
	await frames(650)
	check(room.get_node("Gate").is_open,"gate stays open after block expires")
	Input.action_press("move_right")
	for i in 480:
		await frames(1)
		if room.is_solved:
			break
	Input.action_release("move_right")
	check(room.is_solved,"actual exit completes Spore Sea")
	room.queue_free()
	await frames(3)
	print("RESULT %d failures" % failures)
	await preload("res://tests/test_shutdown.gd").finish(self,failures)
