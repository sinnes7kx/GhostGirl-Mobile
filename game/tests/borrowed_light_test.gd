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
	for i in 1000:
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
func stand(p: Player,at: Vector2,facing: int) -> void:
	p.global_position = at
	p.velocity = Vector2.ZERO
	p.facing = facing
	await frames(12)
func _run() -> void:
	var room := load("res://rooms/borrowed_light.tscn").instantiate() as Room
	add_child(room)
	var p := room.get_node("Player") as Player
	var upper = room.get_node("UpperBridge")
	var lower = room.get_node("LowerBridge")
	var gate := room.get_node("Gate") as Gate
	var cargo := room.get_node("Counterweight") as Crate
	await frames(15)
	check(p.is_on_floor() and upper.active and not lower.active and not gate.is_open,"one source initially supplies crown only")
	# Fixture positions exercise specific real-world interactions independently;
	# traversal across both actual collision bridges is movement-driven.
	await stand(p,Vector2(1300,2200),1)
	await cast()
	check(not upper.active and lower.active and upper._shape.disabled and not lower._shape.disabled,"projectile reroutes one supply; previous bridge loses collision")
	await frames(900)
	check(not upper.active and lower.active,"routing never expires")
	await stand(p,Vector2(1300,2200),1)
	await cast()
	check(upper.active and not lower.active,"same projectile can freely restore prior route")
	await stand(p,Vector2(2150,1500),1)
	await cast()
	check(not room.receiver_latched and not gate.is_open,"unpowered gallery receiver cannot be charged")
	# Deliberately lose the crate on a lower floor, verify recovery.
	var lost := Vector2(2300,1478)
	cargo.global_position = lost
	PhysicsServer2D.body_set_state(cargo.get_rid(),PhysicsServer2D.BODY_STATE_TRANSFORM,Transform2D(0.0,lost))
	await frames(65)
	check(cargo.global_position.distance_to(Vector2(2250,778))<12.0 and not room._recovering,"lost cargo returns to crown alcove")
	await stand(p,Vector2(1330,800),1)
	await walk_to(p,2195.0)
	check(absf(p.position.y-800.0)<8.0,"crown bridge supports real walking")
	Input.action_press("hand")
	await frames(2)
	Input.action_release("hand")
	await frames(55)
	check(p.carried==cargo,"physical counterweight picked up")
	await walk_to(p,1344.0)
	Input.action_press("hand")
	await frames(65)
	Input.action_release("hand")
	await frames(65)
	check(p.carried==null and room.support_latched and upper.mechanically_supported,"return cargo to plate installs mechanical support")
	await stand(p,Vector2(1300,2200),1)
	await cast()
	check(not room.upper_route and upper.active and lower.active,"one live supply plus mechanical support enables both bridges")
	await stand(p,Vector2(1330,1500),1)
	await walk_to(p,2140.0)
	check(absf(p.position.y-1500.0)<8.0,"gallery bridge supports real walking")
	await cast()
	check(room.receiver_latched and gate.is_open,"powered receiver opens crown exit")
	await stand(p,Vector2(1300,2200),1)
	await cast()
	check(room.receiver_latched and not gate.is_open and upper.active and not lower.active,"exit requires live gallery supply; support persists")
	await stand(p,Vector2(1300,2200),1)
	await cast()
	check(gate.is_open and upper.active and lower.active,"restoring supply restores exit without repeating solved tasks")
	await stand(p,Vector2(1330,800),1)
	await walk_to(p,2890.0)
	check(room.is_solved,"supported bridge leads to actual exit")
	print("RESULT %d failures" % failures)
	await preload("res://tests/test_shutdown.gd").finish(self,failures)
