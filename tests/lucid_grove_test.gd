extends Node
const STONE := preload("res://props/conjured_moonstone.gd")
var failures := 0

func _ready() -> void:
	_run.call_deferred()

func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ")+label)
	if not ok:
		failures += 1

func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func _run() -> void:
	var room = preload("res://rooms/prototypes/lucid_grove.tscn").instantiate()
	add_child(room)
	var p: Player = room.get_node("Player")
	await frames(30)
	check(p.is_on_floor(),"safe grounded spawn")
	p.facing = 1
	Input.action_press("conjure")
	await frames(2)
	Input.action_release("conjure")
	var stone: RigidBody2D = p.get("_conjured_stone")
	check(is_instance_valid(stone),"actual input summons moonstone")
	if not is_instance_valid(stone):
		room.queue_free()
		await frames(3)
		get_tree().quit(1)
		return
	var initial := stone.global_position
	check(stone.freeze and initial.x > p.global_position.x,"facing-relative frozen block")
	var ledge: Block = room.get_node("CastingLedge")
	check(initial.x-22.0 > ledge.global_position.x+ledge.size.x,"stone clears permanent ledge edge")
	check(not p.try_conjure_moonstone(),"one active block limit")
	await frames(120)
	check(stone.freeze and stone.global_position.distance_to(initial)<0.1,"suspension holds position")
	await frames(180)
	check(not stone.freeze and bool(stone.get("released")),"gravity release")
	check(bool(room.shelf.get("fallen")),"physical weight collapses fragile shelf")
	print("Moonstone after drop: ",stone.global_position," velocity: ",stone.linear_velocity," plate: ",room.plate.global_position," pressed: ",room.plate.pressed)
	check(room.latched and room.gate.is_open,"pressure plate latches gate")
	await frames(650)
	check(not is_instance_valid(stone),"temporary block expires")
	check(room.gate.is_open,"gate stays open after expiration")
	check(p.try_conjure_moonstone(),"repeatable summon")
	await frames(920)
	check(not is_instance_valid(p.get("_conjured_stone")),"second stone expires before exit traversal")
	Input.action_press("move_right")
	for i in 480:
		await frames(1)
		if room.is_solved:
			break
	Input.action_release("move_right")
	check(room.is_solved,"actual walking exit completes prototype")
	room.queue_free()
	await frames(3)
	print("RESULT %d failures" % failures)
	await preload("res://tests/test_shutdown.gd").finish(self,failures)
