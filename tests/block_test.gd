extends "res://tests/cosmetic_motion_render_test.gd"
## One block prefab: every look is different, keeps its size and its collision, and can be jumped up through.
func _run() -> void:
	capture_dir = OS.get_environment("GHOST_GIRL_CAPTURE_DIR")
	if not capture_dir.is_empty(): DirAccess.make_dir_recursive_absolute(capture_dir)
	var backdrop := ColorRect.new()
	backdrop.color = Color("302638")
	backdrop.size = Vector2(1280,720)
	backdrop.z_index = -10
	add_child(backdrop)
	var blocks: Array[Block] = []
	for look: String in Block.Look:
		var i: int = Block.Look[look]
		var block := (load("res://props/block.tscn") as PackedScene).instantiate() as Block
		block.look = i as Block.Look
		block.size = Vector2(192,160)
		block.position = Vector2(30+i%4*240,40+i/4*210)
		add_child(block)
		blocks.append(block)
		var shape := block.get_node("CollisionShape2D") as CollisionShape2D
		check(shape.shape.size==block.size and shape.position==block.size*0.5,"as solid as it looks: "+look)
	# Thin platforms and tall pillars in the newer looks.
	for i in 4:
		var thin := (load("res://props/block.tscn") as PackedScene).instantiate() as Block
		thin.look = (i+3) as Block.Look
		thin.size = Vector2(224,32)
		thin.one_way = true
		thin.position = Vector2(30+i*240,480)
		add_child(thin)
		check((thin.get_node("CollisionShape2D") as CollisionShape2D).one_way_collision,"a platform to jump up through, look %d" % thin.look)
		var tall := (load("res://props/block.tscn") as PackedScene).instantiate() as Block
		tall.look = (i+3) as Block.Look
		tall.size = Vector2(64,330)
		tall.position = Vector2(1000+i*70,330)
		add_child(tall)
	await frames(6)
	await capture("blocks")
	await RenderingServer.frame_post_draw
	var shot := get_viewport().get_texture().get_image()
	var pictures: Array[Image] = []
	for block in blocks:
		pictures.append(shot.get_region(Rect2i(block.position,block.size)))
	for a in pictures.size():
		for b in a:
			var far := 0.0
			for y in range(0,160,8):
				for x in range(0,192,8):
					var p := pictures[a].get_pixel(x,y)
					var q := pictures[b].get_pixel(x,y)
					far += absf(p.r-q.r)+absf(p.g-q.g)+absf(p.b-q.b)
			check(far/480.0>0.05,"%s and %s do not look the same (%.2f)" % [Block.Look.keys()[a],Block.Look.keys()[b],far/480.0])
	for property: Dictionary in blocks[0].get_property_list():
		if property.name=="look": check(not "Stone:1" in property.hint_string and property.hint_string.count(":")==6,"the same look is not offered twice")
	var moon := load("res://art/reflections/night_glass.png") as Texture2D
	blocks[0].surface_texture = moon
	blocks[0].texture_size = 64.0
	blocks[1].surface_texture = moon
	var phase := (load("res://kit/phase_block.tscn") as PackedScene).instantiate()
	phase.surface_texture = moon
	phase.position = Vector2(30,560)
	add_child(phase)
	var window := (load("res://kit/decor_window.tscn") as PackedScene).instantiate()
	window.picture = moon
	window.position = Vector2(300,530)
	window.size = Vector2(120,160)
	add_child(window)
	await frames(20)
	await capture("own_pictures")
	await RenderingServer.frame_post_draw
	shot = get_viewport().get_texture().get_image()
	var near := Vector2i(blocks[0].position)+Vector2i(20,30)
	check(shot.get_pixelv(near).is_equal_approx(shot.get_pixelv(near+Vector2i(64,64))),"your own picture repeats at the size you choose")
	check(shot.get_region(Rect2i(blocks[1].position,blocks[1].size)).get_data()!=pictures[1].get_data(),"or is stretched over the block")
	var palette := FileAccess.get_file_as_string("res://addons/ghostgirl_builder/plugin.gd")
	check(palette.count("res://props/block.tscn")==1 and not palette.contains("res://kit/design_") and not palette.contains("res://kit/floor.tscn"),"one block in the Room Builder")
	print("RESULT %d failures" % failures)
	await preload("res://tests/test_shutdown.gd").finish(self,failures)
