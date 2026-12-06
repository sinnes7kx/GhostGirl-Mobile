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
func stand(p: Player,at: Vector2,facing: int=1) -> void:
	p.global_position = at
	p.velocity = Vector2.ZERO
	p.facing = facing
	await frames(15)
func cast() -> void:
	Input.action_press("spell")
	await frames(2)
	Input.action_release("spell")
	await frames(90)
func move_weight(c: Crate,at: Vector2) -> void:
	c.global_position = at
	PhysicsServer2D.body_set_state(c.get_rid(),PhysicsServer2D.BODY_STATE_TRANSFORM,Transform2D(0.0,at))
	c.linear_velocity = Vector2.ZERO
	c.sleeping = false
	await frames(25)
func _run() -> void:
	var room := load("res://rooms/ancient_reliquary.tscn").instantiate() as Room
	add_child(room)
	var p := room.get_node("Player") as Player
	var cargo := room.get_node("Counterweight") as Crate
	var lift := room.get_node("Lift") as MoonLift
	var gate := room.get_node("Gate") as Gate
	var art := room.get_node("Architecture")
	var cat := room.get_node("Catapult")
	await frames(15)
	check(p.is_on_floor() and not lift.powered and not gate.is_open,"grounded start with both circuits unpowered")
	check(art._stone!=null and art._carved!=null and art._floor!=null and art._cogs.size()==3,"textured architecture and animated props imported")
	var angle: float = art._cogs[0].rotation
	await frames(60)
	check(absf(art._cogs[0].rotation-angle)>0.02,"background machinery rotates")
	await stand(p,Vector2(850,1300))
	await cast()
	check(not room.lift_released,"unpowered seal rejects actual spell")
	await move_weight(cargo,Vector2(700,1278))
	check(room._a_live and not room._b_live,"first socket receives weight")
	await cast()
	check(room.lift_released and lift.powered,"actual moon projectile permanently releases lift")
	await frames(900)
	check(room.lift_released and lift.phase<0.01,"lift remains released and docked indefinitely")
	await move_weight(cargo,Vector2(1280,1278))
	check(not room._a_live and room._b_live and room.lift_released,"same weight powers other socket")
	await stand(p,Vector2(350,1300))
	await cast()
	await frames(240)
	check(lift.phase>0.99 and absf(p.position.y-650.0)<8.0,"actual spell transports rider")
	await stand(p,Vector2(490,650))
	await cast()
	check(cat.launches==0,"unpowered catapult stays still")
	await stand(p,Vector2(1000,650))
	await cast()
	check(room.seal_released and gate.is_open and not room.route_qualified,"normal puzzle opens exit independently of secret")
	await stand(p,Vector2(490,650))
	Input.action_press("spell")
	await frames(2)
	Input.action_release("spell")
	check(cat.launches==1 and p._catapult_active,"explicit cast fires powered catapult")
	await frames(90)
	print("catapult landing ",p.position," floor ",p.is_on_floor())
	check(p.is_on_floor() and absf(p.position.y-430.0)<8.0,"physical catapult arc lands on secret alcove")
	check(room.route_qualified and room.get_node("HiddenWatch").visited_this_run,"optional catapult route qualifies stopwatch")
	await stand(p,Vector2(1510,650))
	check(room.is_solved,"actual exit completes room")
	print("RESULT %d failures" % failures)
	await preload("res://tests/test_shutdown.gd").finish(self,failures)
