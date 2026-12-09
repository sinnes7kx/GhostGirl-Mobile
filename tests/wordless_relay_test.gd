extends Node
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
	var room = load("res://rooms/prototypes/stone_relay.tscn").instantiate()
	add_child(room)
	await frames(30)
	var hud = room.get_node("HUD")
	check(not hud._hint.visible and hud._hint.text.is_empty(),"relay has no instructional HUD text")
	for label in room.labels:
		check(not label.visible,"socket inscription hidden during play")
	check(hud._guides[0].visible and not hud._guides[1].visible and not hud._guides[2].visible,"only next socket shows guidance")
	# Fixture placement isolates presentation; the existing relay solve uses
	# real movement and carry/drop input.
	var stone: Crate = room.stone
	PhysicsServer2D.body_set_state(stone.get_rid(),PhysicsServer2D.BODY_STATE_TRANSFORM,Transform2D(0.0,Vector2(700,598)))
	stone.global_position = Vector2(700,598)
	stone.linear_velocity = Vector2.ZERO
	stone.sleeping = false
	await frames(30)
	check(room.charged==0 and hud._guides[0].visible and hud._guides[1].visible and hud._guides[1].modulate.r>hud._guides[1].modulate.g,"wrong socket glows amber while correct socket remains lit")
	PhysicsServer2D.body_set_state(stone.get_rid(),PhysicsServer2D.BODY_STATE_TRANSFORM,Transform2D(0.0,Vector2(360,598)))
	stone.global_position = Vector2(360,598)
	stone.linear_velocity = Vector2.ZERO
	stone.sleeping = false
	await frames(60)
	check(room.charged==1 and not hud._guides[0].visible and hud._guides[1].visible and room.sockets[0].get_node("ChargeGlow").visible,"charge glow remains and guidance moves to next socket")
	print("RESULT %d failures" % failures)
	await preload("res://tests/test_shutdown.gd").finish(self,failures)
