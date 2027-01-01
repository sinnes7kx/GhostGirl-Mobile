extends "res://tests/cosmetic_motion_render_test.gd"
## The hooks, spells and companions cut from the painted looks: owned, worn, thrown and cast like any other.
const LOOKS := [
	["hook_dark_matter","","companion_lantern_moth"],
	["hook_reaper_crescent","glow_void_rose","companion_violet_butterfly"],
	["hook_prism_aurora","glow_prism_swirl","companion_prism_butterfly"],
	["","glow_orrery","companion_clockwork_owl"],
	["hook_rose_scythe","","companion_lantern_moth"],
	["hook_soul_reaper","","companion_little_reaper"]]

func _run() -> void:
	capture_dir = OS.get_environment("GHOST_GIRL_CAPTURE_DIR")
	var cos := get_tree().root.get_node("Cosmetics")
	if not capture_dir.is_empty(): DirAccess.make_dir_recursive_absolute(capture_dir)
	var backdrop := ColorRect.new()
	backdrop.color = Color("302638")
	backdrop.size = Vector2(1280,720)
	backdrop.z_index = -10
	add_child(backdrop)
	cos.save_path = "user://painted_looks_fixture.json"
	cos.reset()
	var hidden: Dictionary = cos.hook_appearance()
	for look: Array in LOOKS:
		for id: String in look:
			if id.is_empty(): continue
			var entry: Dictionary = cos.item(id)
			check(cos.cosmetic_art_available(id) and cos.wardrobe_icon(id)!=null,"world, card and wardrobe art "+id)
			check(cos.chest_pool(int(entry.tier)).has(entry),"can be found in a Memory Chest "+id)
			for tint in entry.tints.size():
				check(not cos.describe({"id":id,"tint":tint,"wear":0,"shimmer":false}).is_empty(),"tint %d of %s" % [tint,id])
	check(float(cos.TIER_ODDS[4])>0.0 and not cos.chest_pool(4).is_empty(),"Eternal has something to give again")
	for id: String in ["companion_little_reaper","trail_golden_hours"]:
		check(cos.single_texture(id)==cos.wardrobe_icon(id) and cos.single_texture(id)!=cos.look_texture(id),"one picture, not the whole sheet "+id)
	var pet = preload("res://effects/cosmetic_accessories.gd")
	check(pet.pet_cell(Vector2i(8,6),0.0,1)!=pet.pet_cell(Vector2i(8,6),0.0,-1),"the little reaper looks the way she goes")
	var mirror: Control = load("res://ui/wardrobe_mirror.tscn").instantiate()
	mirror.position = Vector2(340,40)
	mirror.size = Vector2(600,640)
	add_child(mirror)
	for i in LOOKS.size():
		var look := {}
		for id: String in LOOKS[i]:
			if not id.is_empty(): look[cos.item(id).slot] = {"id":id,"tint":0}
		mirror.set_look(look)
		await frames(20)
		if look.has("hook"):
			check(mirror.held_hook._head==cos.look_texture(LOOKS[i][0]) and mirror._hook==cos.single_texture(LOOKS[i][0]) and mirror._hook!=hidden.head,"her own hook in her hand "+LOOKS[i][0])
			check(cos.hook_appearance_for(look.hook).grip==cos.item(LOOKS[i][0]).grip,"held at its handle "+LOOKS[i][0])
		check(mirror.accessories.companion==cos.look_texture(LOOKS[i][2]),"companion beside her "+LOOKS[i][2])
		await capture("look_%d" % i)
	mirror.queue_free()
	await frames(2)
	for look: Array in LOOKS:
		if not str(look[1]).is_empty():
			await shot(look[1],true)
			await shot(look[1],false)
	for look: Array in LOOKS:
		if not str(look[0]).is_empty(): await hook_skin(look[0])
	cos.save_game()
	cos.load_game()
	check(cos.owned.size()==5 and cos.worn_instance("hook").id=="hook_soul_reaper","worn hook survives saving")
	print("RESULT %d failures" % failures)
	await preload("res://tests/test_shutdown.gd").finish(self,failures)
