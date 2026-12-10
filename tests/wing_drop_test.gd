extends Node
const Wardrobe := preload("res://autoload/cosmetics.gd")
var failures := 0
func _ready() -> void:
	_run.call_deferred()
func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ")+label)
	if not ok:
		failures += 1
func rng_for(id: String) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	for seed_value in 10000:
		rng.seed = seed_value
		if Wardrobe.wing_drop_id(rng.randf())==id:
			rng.seed = seed_value
			return rng
	return rng
func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
func _run() -> void:
	check(Wardrobe.wing_drop_id(0.0)=="wings_nocturne" and Wardrobe.wing_drop_id(0.0299)=="wings_nocturne","Nocturne is 3 percent")
	check(Wardrobe.wing_drop_id(0.03)=="wings_pale_moth" and Wardrobe.wing_drop_id(0.1499)=="wings_pale_moth","Pale Moth is 12 percent")
	check(Wardrobe.wing_drop_id(0.15).is_empty() and Wardrobe.wing_drop_id(0.999).is_empty(),"85 percent yields no wings")
	var wardrobe := Wardrobe.new()
	wardrobe.save_path = "user://wing_drop_fixture.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(wardrobe.save_path))
	wardrobe.rolls_since_rose = 4
	wardrobe.rolls_since_moonlit = 9
	wardrobe.total_rolls = 12
	check(wardrobe.roll_wing_drop("daily_moon_circuit",rng_for("wings_nocturne")).is_empty() and wardrobe.roll_wing_drop("jade_ascent",rng_for("wings_nocturne")).is_empty(),"daily and prototypes excluded")
	check(wardrobe.roll_wing_drop("weighed_door",rng_for("")).is_empty() and wardrobe.owned.is_empty(),"no-drop leaves ownership unchanged")
	var pale := wardrobe.roll_wing_drop("weighed_door",rng_for("wings_pale_moth"))
	check(pale.id=="wings_pale_moth" and pale.source=="campaign_drop" and wardrobe.owned.size()==1 and wardrobe.equipped.is_empty(),"earned Pale Moth is saved without auto-equip")
	var rare := wardrobe.roll_wing_drop("lantern_bride",rng_for("wings_nocturne"))
	check(rare.id=="wings_nocturne" and wardrobe.owned.size()==2,"earned Nocturne added")
	var duplicate := wardrobe.roll_wing_drop("weighed_door",rng_for("wings_pale_moth"))
	check(duplicate.duplicate and wardrobe.owned.size()==2 and wardrobe.thread==2,"exact Pale duplicate becomes two Thread")
	wardrobe.roll_wing_drop("lantern_bride",rng_for("wings_nocturne"))
	check(wardrobe.owned.size()==2 and wardrobe.thread==6,"exact Nocturne duplicate becomes four Thread")
	check(wardrobe.rolls_since_rose==4 and wardrobe.rolls_since_moonlit==9 and wardrobe.total_rolls==12,"independent drop does not alter chest pity")
	wardrobe.equip(1)
	wardrobe.load_game()
	check(wardrobe.worn_instance("wings").id=="wings_nocturne" and wardrobe.thread==6,"ownership, equip and Thread survive reload")
	check(wardrobe.wearable_texture("wings_nocturne")!=null and wardrobe.wearable_texture("wings_pale_moth")!=null,"actual wearable artwork available")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(wardrobe.save_path))
	wardrobe.free()
	# Completion fixture isolates the award from the existing real-input solve.
	var tree := get_tree()
	var room := load("res://rooms/weighed_door.tscn").instantiate() as Room
	tree.root.add_child(room)
	tree.current_scene = room
	await frames(25)
	var hud = room.get_node("HUD")
	hud._wing_drop_rng = rng_for("wings_nocturne")
	var prior := Cosmetics.owned.size()
	room._on_exit()
	check(Cosmetics.owned.size()==prior+1 and Cosmetics.owned.back().id=="wings_nocturne","real completion handler awards exactly one drop")
	check(hud.get_node_or_null("WingDropReveal") is TextureRect and not hud.reward.visible,"transparent artwork reveal, no chest or text prompt")
	room.solved.emit()
	check(Cosmetics.owned.size()==prior+1,"repeat completion signal cannot award twice")
	await frames(15)
	var reveal := hud.get_node_or_null("WingDropReveal") as TextureRect
	check(is_instance_valid(reveal) and reveal.modulate.a>0.95 and reveal.size==Vector2(204,160),"reward artwork rises at its intended size and opacity")
	var capture_path := OS.get_environment("GHOST_WING_CAPTURE")
	if not capture_path.is_empty() and DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		check(get_viewport().get_texture().get_image().save_png(capture_path)==OK,"actual wing reveal captured")
	await frames(180)
	check(is_instance_valid(tree.current_scene) and tree.current_scene.scene_file_path.ends_with("lantern_bride.tscn") and not Controls.scene_veil.active,"automatic campaign advance after visual reveal")
	if is_instance_valid(tree.current_scene) and tree.current_scene!=self:
		var current := tree.current_scene
		tree.current_scene = self
		current.queue_free()
	await frames(3)
	print("RESULT %d failures" % failures)
	await preload("res://tests/test_shutdown.gd").finish(self,failures)
