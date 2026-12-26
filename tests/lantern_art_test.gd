extends Node
## Lantern Bride's light, its recoveries, and the shortcuts that must not work.
var failures := 0
var room: Room
var p: Player
var lantern: Crate
var gate: Gate
func _ready() -> void:
	_run.call_deferred()
func check(ok: bool,label: String) -> void:
	print(("PASS " if ok else "FAIL ")+label)
	if not ok:
		failures += 1
func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
func place(at: Vector2) -> void:
	lantern.global_position = at
	PhysicsServer2D.body_set_state(lantern.get_rid(),PhysicsServer2D.BODY_STATE_TRANSFORM,Transform2D(0.0,at))
	lantern.linear_velocity = Vector2.ZERO
	lantern.sleeping = false
func stand(at: Vector2,way: int = 1) -> void:
	p.global_position = at
	p.velocity = Vector2.ZERO
	p.facing = way
func fresh() -> void:
	if is_instance_valid(room):
		room.queue_free()
		await frames(3)
	room = load("res://rooms/lantern_bride.tscn").instantiate() as Room
	room.get_node("HiddenWatch").save_path = "user://lantern_art_fixture.cfg"
	add_child(room)
	p = room.get_node("Player") as Player
	lantern = room.get_node("Crate") as Crate
	gate = room.get_node("Gate") as Gate
	await frames(20)
func throw_from(at: Vector2,way: int) -> void:
	lantern.set_carried(false)
	stand(at,way)
	p.pick_up(lantern)
	await frames(1)
	p.throw()

func _run() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://lantern_art_fixture.cfg"))
	await fresh()
	var painting := room.get_node("HallPainting") as TextureRect
	var watch := room.get_node("HiddenWatch")
	var high := room.get_node("HighCandles") as CandleSconce
	var low := room.get_node("LowCandles") as CandleSconce
	var ring := room.get_node("Ring") as LanternRing
	check(is_equal_approx(painting.size.aspect(),Vector2(painting.texture.get_size()).aspect()),"original painting proportions preserved")
	check(lantern.get_node("PaintedLantern") is Sprite2D and gate.get_node("Bars") is Sprite2D,"painted puzzle layers are scene nodes")
	check(high.energy==0.0 and low.energy==0.0 and not watch.get_node("PaintedWatch").visible,"candles begin cold, the watch hidden")
	# Light, nothing else, makes the ring real.
	place(Vector2(1340,317))
	await frames(40)
	check(ring.lit and ring.is_in_group("hook_target") and high.lit and not gate.is_open,"light on the chasm lace wakes the ring and one candle")
	stand(Vector2(1070,619))
	await frames(4)
	p.fire_hook()
	await frames(40)
	check(p.hook_state==Player.Hook.SWINGING,"she swings")
	place(Vector2(735,598))
	await frames(4)
	check(p.hook_state==Player.Hook.IDLE and not ring.is_in_group("hook_target"),"a ring that loses its light lets go of her")
	await frames(120)
	check(p.global_position.distance_to(p.spawn_point)<10.0 and not p._fading,"and the chasm sends her back to the start")
	# Recoveries.
	place(Vector2(1250,970))
	await frames(60)
	check(lantern.global_position.distance_to(Vector2(735,598))<10.0,"a lantern lost from the first bank comes home")
	place(Vector2(1900,598))
	stand(Vector2(620,619))
	await frames(20)
	check(room.can_recall(),"thrown out of reach, it can be called back")
	Input.action_press("spell")
	await frames(2)
	Input.action_release("spell")
	await frames(90)
	check(lantern.global_position.distance_to(Vector2(735,598))<10.0 and not room.can_recall(),"by a real cast at the seal on the column")
	stand(Vector2(1556,619))
	await frames(10)
	place(Vector2(1250,970))
	await frames(60)
	check(lantern.global_position.distance_to(room.far_home)<10.0,"a lantern lost from the far bank stays on her side")
	stand(Vector2(1250,700))
	await frames(130)
	check(p.global_position.distance_to(p.spawn_point)<10.0 and lantern.global_position.distance_to(Vector2(735,598))<10.0,"if she falls as well, both begin again together")
	place(Vector2(2120,598))
	await frames(60)
	check(lantern.global_position.x<gate.global_position.x,"a lantern beyond the shut gate returns")
	# No one place on the ground opens the gate.
	var opened := false
	stand(Vector2(620,619))
	for x in range(1441,2020,28):
		place(Vector2(x,598))
		await frames(24)
		opened = opened or gate.is_open
	check(not opened,"no place on the far floor reaches both candles")
	place(Vector2(1661,520))
	await frames(40)
	check(low.lit and not high.lit and not gate.is_open,"nor does the low lace")
	var held := 0
	for x in [1472,1491,1506,1521,1541,1560]:
		place(Vector2(x,433))
		await frames(30)
		held += 1 if gate.is_open and absf(lantern.global_position.y-443.0)<3.0 else 0
	check(held==6,"anywhere on the high lace does")
	check(gate.is_open and not gate.raised and gate.get_node("Bars").visible,"the open gate waits for her")
	stand(gate.global_position+Vector2(-120,-1))
	await frames(60)
	check(not gate.get_node("Bars").visible,"and rises clear as she comes")
	place(Vector2(1476,598))
	await frames(90)
	check(not gate.is_open and gate.get_node("Bars").visible and low.energy<0.05,"take the light away and it shuts")
	stand(Vector2(2070,619))
	await frames(10)
	check(gate.is_open,"nobody is ever locked in behind it")
	# Throws: every spot on the near lace is good, the floor never is.
	await fresh()
	var landed := 0
	for x in range(940,1046,17):
		await throw_from(Vector2(x,519),1)
		await frames(110)
		landed += 1 if room.get_node("Ring").lit and absf(lantern.global_position.y-318.0)<4.0 else 0
		print("throw from ",x," -> ",lantern.global_position.round())
	check(landed==7,"a throw from anywhere on the near lace catches: %d of 7"%landed)
	# With the light on that lace, wherever it fell, her empty hands choose the ring.
	for x in [1285,1392]:
		place(Vector2(x,317))
		for from in [1015,1045,1070]:
			stand(Vector2(from,619))
			await frames(12)
			check(p.candidate==room.get_node("Ring"),"lantern at %d, she at %d: the ring is aimed at"%[x,from])
	stand(Vector2(1436,619),-1)
	await frames(12)
	check(p.candidate==lantern,"from the far bank it is the lantern")
	var cheated := false
	for x in range(745,1082,16):
		await throw_from(Vector2(x,619),1)
		await frames(100)
		cheated = cheated or room.get_node("Ring").lit
	check(not cheated,"no throw from the floor lights the ring for good")
	# From the high lace she cannot jump the gate and skip the ring.
	place(Vector2(1516,433))
	await frames(20)
	stand(Vector2(1516,464))
	await frames(12)
	Input.action_press("move_right")
	for i in 260:
		if p.global_position.x>1564.0:
			Input.action_press("jump")
		await frames(1)
		if p.global_position.x>1800.0 and gate.is_open:
			place(Vector2(1456,598))
	Input.action_release("jump")
	Input.action_release("move_right")
	print("jumped to ",p.global_position)
	check(p.global_position.x<gate.global_position.x and not room.is_solved,"the gate cannot be jumped from the high lace")
	# The watch, by carrying the light the wrong way first.
	await fresh()
	stand(Vector2(685,619))
	await frames(5)
	Input.action_press("hand")
	await frames(2)
	Input.action_release("hand")
	await frames(40)
	Input.action_press("move_left")
	for i in 260:
		await frames(1)
		if p.position.x<=205.0:
			break
	Input.action_release("move_left")
	await frames(10)
	watch = room.get_node("HiddenWatch")
	check(watch.collected and room.route_qualified and room.watch_count()=="1/1","light carried back to the mirror finds the watch")
	var saved := ConfigFile.new()
	check(saved.load(watch.save_path)==OK and saved.get_value("watches","lantern_bride",false),"and it is saved")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(watch.save_path))
	print("RESULT %d failures" % failures)
	await preload("res://tests/test_shutdown.gd").finish(self,failures)
