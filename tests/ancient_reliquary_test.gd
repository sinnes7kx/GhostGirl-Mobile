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
	var launcher = room.get_node("CargoCatapult")
	await frames(15)
	check(p.is_on_floor() and not lift.powered and not gate.is_open,"grounded start with both circuits unpowered")
	check(art._stone!=null and art._carved!=null and art._floor==art._carved,"coherent stone coping replaces checkerboard")
	check(art._lamp_roots.size()==5,"integrated lanterns retained")
	var installed := ResourceLoader.exists(art.PAINTING_PATH,"Texture2D")
	check((art._painting!=null)==installed and art.PAINTING_RECT==Rect2(room.bounds),"registered painting or safe material fallback")
	if installed:
		check(art._painting.get_size()==Vector2(1600,1550),"memorial painting uses exact room dimensions")
	check(room.get_node("CryptWest").position==Vector2(0,1300) and room.get_node("GalleryEast").position==Vector2(500,650) and room.get_node("DockCatch").position==Vector2(200,1370),"gallery and catch align with the widened lift shaft")
	# Test a genuine unheld throw on each floor, including the old upper
	# recovery threshold. Restore fixture positions for the circuit tests.
	await stand(p,Vector2(520,1300))
	await move_weight(cargo,Vector2(565,1278))
	p.pick_up(cargo)
	await frames(40)
	Input.action_press("hand")
	await frames(2)
	Input.action_release("hand")
	var recovered := false
	for i in 100:
		await frames(1)
		recovered = recovered or cargo._respawning
	check(not recovered and p.carried==null and not cargo.freeze,"lower throw never triggers false recovery")
	await stand(p,Vector2(520,650))
	await move_weight(cargo,Vector2(565,628))
	check(not cargo._respawning and cargo.position.y<700.0,"upper gallery is valid cargo space")
	p.pick_up(cargo)
	await frames(40)
	Input.action_press("hand")
	await frames(2)
	Input.action_release("hand")
	recovered = false
	for i in 100:
		await frames(1)
		recovered = recovered or cargo._respawning
	check(not recovered and p.carried==null and cargo.position.y<700.0,"upper throw remains in the room")
	await move_weight(cargo,Vector2(520,1278))
	await stand(p,Vector2(850,1300))
	await cast()
	check(not room.lift_released,"unpowered seal rejects actual spell")
	await move_weight(cargo,Vector2(700,1278))
	check(room._a_live and not room._b_live,"first socket receives weight")
	await cast()
	check(room.lift_released and lift.powered,"actual moon projectile permanently releases lift")
	await frames(900)
	check(room.lift_released and lift.phase<0.01,"lift remains released and docked indefinitely")
	check(launcher.powered and launcher.can_receive_moonlight(),"settled cube arms cargo catapult")
	p.spell_range = 360.0
	await stand(p,Vector2(150,1300))
	await cast()
	check(launcher.cargo_launches==0,"out-of-range spell cannot launch cargo")
	p.spell_range = 720.0
	await stand(p,Vector2(510,1300),-1)
	await cast()
	check(launcher.cargo_launches==0,"wrong-facing spell cannot launch cargo")
	await stand(p,Vector2(510,1300))
	var wall := Block.new()
	wall.position = Vector2(600,1150)
	wall.size = Vector2(20,150)
	room.add_child(wall)
	await frames(3)
	await cast()
	check(launcher.cargo_launches==0,"solid wall blocks remote catapult activation")
	wall.queue_free()
	await frames(3)
	Input.action_press("spell")
	await frames(2)
	Input.action_release("spell")
	check(launcher.cargo_launches==0,"remote cast does not launch before projectile contact")
	await frames(25)
	check(launcher.cargo_launches==1 and cargo.global_position.x>720.0 and cargo.global_position.y<1250.0 and p.is_on_floor(),"projectile contact launches physical cube, not player")
	await frames(120)
	print("cargo catapult landing ",cargo.global_position," velocity ",cargo.linear_velocity)
	check(cargo.global_position.x>950.0 and absf(cargo.global_position.y-1278.0)<8.0 and cargo.linear_velocity.length()<35.0,"cube travels and settles on crypt floor")
	await cast()
	check(launcher.cargo_launches==1,"empty cradle does not fire")
	# Place on the receiver to independently test its circuit (the catapult
	# transports cargo near the socket, not an automatic plate snap).
	await move_weight(cargo,Vector2(1280,1278))
	check(not room._a_live and room._b_live and room.lift_released,"same weight powers other socket")
	await stand(p,Vector2(350,1300))
	await cast()
	await frames(240)
	check(lift.phase>0.99 and absf(p.position.y-650.0)<8.0,"actual spell transports rider")
	await stand(p,Vector2(490,650),-1)
	await cast()
	check(cat.launches==0 and not room.seal_released,"unpowered catapult stays still")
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
