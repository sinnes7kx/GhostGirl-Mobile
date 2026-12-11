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
	add_child(room)
	var p := room.get_node("Player") as Player
	var lift := room.get_node("EntryLift") as MoonLift
	var gate := room.get_node("Gate") as Gate
	await frames(15)
	check(room.bounds.size == Vector2i(1440,1120) and p.is_on_floor(),"compact two-floor chamber starts grounded")
	check(room.beam.size()>=2 and room.beam[0]==Vector2(180,900),"beam starts at lower-floor lantern")
	check(not room.first_powered and not gate.is_open and not lift.powered,"initial beam misses both receivers")
	var lifts := 0
	for child in room.get_children():
		if child is MoonLift:
			lifts += 1
	check(lifts==1 and room.MIRRORS.size()==2,"only one lift and two mirrors")
	_test_lift_paint(lift)
	var materials: Array[Texture2D] = room.get_node("Architecture")._materials
	var all_loaded := materials.size()==3
	for material in materials:
		all_loaded = all_loaded and material!=null and material.get_size()==Vector2(256,256)
	check(all_loaded,"original raster architecture materials retained")
	var optics := preload("res://art/reflections/optics_source.gd")
	check(room._art.size()==optics.load_set().size(),"installed optical painting set or complete legacy fallback")
	var architecture := room.get_node("Architecture")
	var windows := architecture.get_children().filter(func(node: Node) -> bool: return String(node.name).begins_with("ExteriorMist"))
	check(windows.size()==6 and windows.all(func(node: Node) -> bool: return node is Polygon2D and node.material is ShaderMaterial),"six clipped exterior cloud layers behind gameplay")
	var grille := room.get_node("UpperGrille")
	check(grille.collision_layer==8 and grille.collision_mask==0,"painted grille still blocks player but not beam")
	check((lift._optical_deck!=null)==ResourceLoader.exists("res://art/reflections/optics/lift_deck.png","Texture2D"),"Hall deck artwork installed or safe fallback")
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
	# Board the adjacent lift with real movement and jump.
	await walk_to(p,825.0,350)
	Input.action_press("jump")
	Input.action_press("move_right")
	await frames(10)
	Input.action_release("jump")
	Input.action_release("move_right")
	await frames(250)
	check(lift.phase>=0.99 and absf(p.global_position.y-490.0)<12.0,"single lift carries actual player upstairs")
	var folder := OS.get_environment("GHOST_GIRL_M03_CAPTURE_DIR")
	if not folder.is_empty():
		DirAccess.make_dir_recursive_absolute(folder)
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var image := get_viewport().get_texture().get_image()
		check(image!=null and not image.is_empty() and image.save_png(folder.path_join("04_lift_top.png"))==OK,"capture actual docked lift")
	await walk_to(p,765.0,120)
	check(absf(p.global_position.y-490.0)<8.0,"player reaches upper mirror")
	p.facing = -1
	await tap_spell()
	check(room.orientations==[-1,1] and room.active_receiver==1 and not gate.is_open and not room.sanctuary_powered,"upper mirror redirects left, unfiltered beam cannot open exit")
	var prism := room.get_node("MoonPrism") as Crate
	# Simulate a missed throw only for recovery coverage.
	var lost := Vector2(1120,958)
	prism.global_position = lost
	PhysicsServer2D.body_set_state(prism.get_rid(),PhysicsServer2D.BODY_STATE_TRANSFORM,Transform2D(0.0,lost))
	await frames(65)
	check(prism.global_position.distance_to(Vector2(285,468))<12.0 and not room._prism_recovering,"lost prism returns to upper alcove")
	await walk_to(p,340.0,350)
	check(absf(p.global_position.y-490.0)<8.0,"walk across optical grille without falling")
	p.facing = -1
	Input.action_press("hand")
	await frames(2)
	Input.action_release("hand")
	await frames(55)
	check(p.carried==prism and not room.prism_transmitting,"real hand pickup")
	await walk_to(p,436.0,120)
	p.facing = 1
	Input.action_press("hand")
	await frames(65)
	Input.action_release("hand")
	await frames(65)
	check(p.carried==null and room.prism_transmitting and room.sanctuary_powered and gate.is_open,"physical prism on nearby cradle opens exit")
	# Exit is on this same floor; no return trip or second elevator required.
	await walk_to(p,55.0,350)
	check(room.is_solved,"walk through upper west exit after circuit is filtered")
	print("RESULT %d failures" % failures)
	await preload("res://tests/test_shutdown.gd").finish(self,failures)

func _test_lift_paint(lift: MoonLift) -> void:
	var paint := preload("res://art/lift_paint.gd")
	for biome in ["Gothic","Aztec"]:
		var texture: Texture2D = paint.deck(biome)
		var rect: Rect2 = paint.bounds(texture,biome)
		check(texture!=null and is_equal_approx(rect.size.x,150.0) and rect.has_point(Vector2(0,0)),"biome deck retains 150-unit walking edge "+biome)
		if OS.get_environment("GHOST_GIRL_REQUIRE_PAINTED_ELEVATORS")=="1":
			check(paint.installed(biome),"installed painted deck "+biome)
			check(texture.get_width()==1024 and texture.get_image().detect_alpha()!=Image.ALPHA_NONE,"high-resolution transparent raster "+biome)
	if paint.installed("Gothic") and paint.installed("Aztec"):
		check(paint.deck("Gothic")!=paint.deck("Aztec"),"different paintings rather than biome recolors")
	check(paint.deck("Aztec",paint.ORIGINAL)==paint.ORIGINAL,"explicit custom art wins")
	check(paint.glow_color("Gothic")!=paint.glow_color("Aztec"),"biome power colors differ")
	var collider := lift.get_node("CollisionShape2D") as CollisionShape2D
	check(collider.shape.size==Vector2(150,18) and collider.position==Vector2(0,9),"art does not change deck collision")
