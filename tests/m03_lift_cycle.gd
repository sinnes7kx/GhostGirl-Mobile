extends Node
## Real scene, physical lift, spell inputs, reflected ray path and exit gate.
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
func cast_at(p: Player, at: Vector2, facing: int) -> void:
	p.global_position = at
	p.velocity = Vector2.ZERO
	p.facing = facing
	await frames(12)
	Input.action_press("spell")
	await frames(2)
	Input.action_release("spell")
	await frames(60)
func walk_to(p: Player, target: float, limit: int = 1200) -> void:
	var action := "move_right" if target > p.global_position.x else "move_left"
	Input.action_press(action)
	for i in limit:
		await frames(1)
		if (p.global_position.x >= target if action == "move_right" else p.global_position.x <= target):
			break
	Input.action_release(action)
	await frames(15)

func tap_spell() -> void:
	Input.action_press("spell")
	await frames(2)
	Input.action_release("spell")
	await frames(60)

func _run() -> void:
	var room := load("res://rooms/hall_of_reflections.tscn").instantiate() as Room
	if OS.get_environment("GHOST_GIRL_LIFT_PREVIEW_BIOME")=="Aztec":
		room.get_node("EntryLift").deck_biome = "Aztec"
	var authored_shape := room.get_node("EntryLift/CollisionShape2D") as CollisionShape2D
	add_child(room)
	var p := room.get_node("Player") as Player
	var lift := room.get_node("EntryLift") as MoonLift
	var gate := room.get_node("Gate") as Gate
	await frames(15)
	var colliders := lift.find_children("*","CollisionShape2D",false,false)
	check(colliders.size()==1 and colliders[0]==authored_shape,"one authored walking collider, no overlapping runtime duplicate")
	check(room.bounds.size == Vector2i(1440,1120) and p.is_on_floor(),"compact two-floor chamber starts grounded")
	check(room.beam.size()>=2 and room.beam[0]==Vector2(180,900),"beam starts at lower-floor lantern")
	check(not room.first_powered and not gate.is_open and not lift.powered,"initial beam misses both receivers")
	var lifts := 0
	for child in room.get_children():
		if child is MoonLift:
			lifts += 1
	check(lifts==1 and room.MIRRORS.size()==2,"only one lift and two mirrors")
	var materials: Array[Texture2D] = room.get_node("Architecture")._materials
	var all_loaded := materials.size()==3
	for material in materials:
		all_loaded = all_loaded and material!=null and material.get_size()==Vector2(256,256)
	check(all_loaded,"original raster architecture materials retained")
	room._on_exit()
	check(not room.is_solved,"unpowered exit cannot complete room")
	# Start with real spell input at the lower floor, without teleporting.
	p.facing = 1
	await tap_spell()
	check(room.orientations==[-1,-1] and room.first_powered and room.active_receiver==0,"lower mirror sends moonlight up to first receiver")
	check(lift.powered and room.get_node("PrismGate").is_open,"first receiver enables lift and nearby prism alcove")
	check(room.beam.size()==4 and room.beam[2].y<room.beam[1].y,"two reflections travel from bottom to upper gallery")
	# Verify the existing solid optical occlusion, without touching saved states.
	var obstruction := Block.new()
	obstruction.position = Vector2(620,680)
	obstruction.size = Vector2(60,40)
	room.add_child(obstruction)
	await frames(4)
	check(room.active_receiver==-1,"solid obstruction blocks rising beam")
	obstruction.queue_free()
	await frames(4)
	check(room.active_receiver==0,"unobstructed beam reaches upper receiver again")
	var art := preload("res://art/lift_paint.gd")
	var deck := art.deck(lift.deck_biome)
	var paint_rect := art.bounds(deck)
	var collision_rect := authored_shape.shape as RectangleShape2D
	check(paint_rect.size.x == 300 and collision_rect.size.x == 300 and paint_rect.position.y == 0.0,"paint and collision share a 300-pixel flush walking edge")
	check(deck.get_image().get_pixel(0,0).a < 0.5,"deck art has a transparent corner")
	await walk_to(p,796.0,350)
	check(p.is_on_floor() and lift.has_rider(),"walks from lower floor onto the lift without jumping")
	var trace := FileAccess.open(OS.get_environment("GHOST_GIRL_TRACE") if not OS.get_environment("GHOST_GIRL_TRACE").is_empty() else "user://m03_lift_cycle.csv",FileAccess.WRITE)
	check(trace!=null,"trace opened")
	if trace==null:
		await preload("res://tests/test_shutdown.gd").finish(self,failures)
		return
	trace.store_line("tick,deck_y,phase,state,rider,player_x,player_y")
	var tick := 0
	for i in 250:
		await frames(1)
		trace.store_csv_line(PackedStringArray([str(tick),str(lift.position.y),str(lift.phase),str(lift._state),str(lift.has_rider()),str(p.position.x),str(p.position.y)]))
		tick += 1
	check(lift.phase>=0.99 and absf(p.global_position.y-490.0)<12.0,"single lift carries actual player upstairs")
	check(lift.has_rider(),"player is still boarded at upper dock")
	# ReflectionLift is intentionally spell-controlled, not an automatic dwell lift.
	for i in 60:
		await frames(1)
		trace.store_csv_line(PackedStringArray([str(tick),str(lift.position.y),str(lift.phase),str(lift._state),str(lift.has_rider()),str(p.position.x),str(p.position.y)]))
		tick += 1
	check(lift._state==2 and lift.phase>=0.99,"reflection deck holds upper landing until commanded")
	await walk_to(p,1055.0,140)
	check(p.is_on_floor() and not lift.has_rider() and absf(p.position.y-lift.upper_y)<2.0,"walks off at the upper dock")
	await walk_to(p,940.0,140)
	check(p.is_on_floor() and lift.has_rider(),"walks back on at the upper dock")
	Input.action_press("spell")
	var descended := false
	for i in 400:
		await frames(1)
		if i==1:
			Input.action_release("spell")
		trace.store_csv_line(PackedStringArray([str(tick),str(lift.position.y),str(lift.phase),str(lift._state),str(lift.has_rider()),str(p.position.x),str(p.position.y)]))
		tick += 1
		descended = descended or lift._state==3
		if descended and lift._state==0:
			break
	check(descended and lift._state==0 and absf(lift.position.y-lift.lower_y)<0.001,"real spell commands lift to original lower dock")
	check(absf(p.position.y-lift.position.y)<12.0 and lift.has_rider(),"player stays aboard through return")
	await walk_to(p,675.0,140)
	check(p.is_on_floor() and not lift.has_rider() and absf(p.position.y-lift.lower_y)<2.0,"walks off at the lower dock")
	trace.close()
	print("RESULT %d failures" % failures)
	await preload("res://tests/test_shutdown.gd").finish(self,failures)
