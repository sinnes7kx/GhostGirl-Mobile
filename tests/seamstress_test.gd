extends Node
var failures := 0
func _ready() -> void:
	_run.call_deferred()
func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ")+label)
	if not ok: failures += 1
func _run() -> void:
	var cos := get_tree().root.get_node("Cosmetics")
	var store := get_tree().root.get_node("Store")
	var hub: Control = load("res://rooms/seamstress.tscn").instantiate()
	add_child(hub)
	await get_tree().process_frame
	var before: int = cos.owned.size()
	var equipped: Dictionary = cos.equipped.duplicate(true)
	var dress: Dictionary = cos.item("dress_moth_wing")
	var hook: Dictionary = cos.item("hook_bleeding_heart")
	hub._open_shop(true)
	check(hub._cards.get_child_count() == store.products().size()+1,"catalog SKU cards and restore control")
	check(hub._collection_canvas.scene_file_path=="res://ui/wardrobe_collection.tscn","collection uses native authored scene")
	check(hub._mirror.scene_file_path=="res://ui/wardrobe_mirror.tscn" and hub._mirror.body==hub._mirror.get_node("Stage/Body"),"mirror uses authored character and accessories")
	check(hub._cards.get_child(0).scene_file_path=="res://ui/cosmetic_card.tscn","store cards instantiate editable template")
	hub._try_on(dress)
	check(hub._preview_id == dress.id and hub._preview_color == Color.WHITE.lerp(Color(str(dress.tints[0][1])),0.55),"temporary dress preview")
	check(cos.owned.size() == before and cos.equipped == equipped,"preview does not grant or equip")
	hub._try_on(hook)
	check(hub._preview_id == hook.id and hub._preview_look.get("dress",{}).get("id","")==dress.id,"preview combines hook and dress")
	hub._close_shop()
	check(hub._preview_id.is_empty() and not hub._shop.visible,"closing restores current look")
	hub._open_shop(false)
	check(hub._cards.get_child_count() == maxi(before,1),"wardrobe lists owned items only")
	hub._open_collection("*")
	await get_tree().process_frame
	check(hub._collection_canvas.visible and not hub._wardrobe_reference.visible,"collection uses one reference-space composition")
	check(is_equal_approx(hub._collection_canvas.scale.x,hub._collection_canvas.scale.y),"collection scale is uniform")
	check(hub._collection_back.custom_minimum_size.x>=196.0 and hub._collection_back.has_node("EtherealFeedback"),"Back has a readable hitbox and feedback")
	check(hub._filter_buttons.size()==5,"five real collection category filters")
	hub._collection_canvas.get_node("CollectionContent/ItemArea/Preview/Content/Browse").pressed.emit()
	hub._filter_buttons["hook"].pressed.emit()
	var hooks := 0
	for inst in cos.owned:
		if cos.item(inst.id).slot=="hook":
			hooks += 1
	check(hub._cards.get_child_count()==maxi(hooks,1),"filter shows only owned hooks")
	if hooks==0:
		check(hub._cards.get_child(0).name=="EmptyCollection","empty category displays a designed empty state")
	hub._wardrobe_filter = ""
	check(not store.is_available(),"unconnected billing stays unavailable")
	hub._close_shop()
	check(cos.owned.size() == before and cos.equipped == equipped,"hub creates no rewards or purchases")
	hub._open_shop(false)
	hub._open_collection("*")
	hub._browse_looks = true
	hub._refresh_cards()
	check(hub._cards.get_child_count()>=before,"locked catalogue accessible")
	var mysteries: Array[Node] = hub._cards.find_children("UnknownIcon","Label",true,false)
	check(mysteries.any(func(label: Node) -> bool: return (label as Label).visible and (label as Label).text=="?"),"locked cosmetic cards use a question mark")
	check(Cosmetics.unlock_requirement(Cosmetics.item("companion_vesper_moth")).contains("Mycelium Heart"),"Spore rewards publish the exact unlock room")
	for card in hub._cards.get_children():
		check(card.scene_file_path=="res://ui/cosmetic_card.tscn","owned and unowned cards use same authored template")
	check(hub._preview_id.is_empty() and cos.owned.size()==before and cos.equipped==equipped,"locked catalogue leaves the wearing preview and ownership alone")
	for slot in ["dress","hook","spell_glow","headpiece","companion"]:
		var count := 0
		for entry: Dictionary in cos.CATALOG:
			if entry.slot==slot:
				count += 1
		check(count>=3,"at least three choices for "+slot)
	var painted := preload("res://art/painted_texture_source.gd")
	var strict := OS.get_environment("GHOST_GIRL_REQUIRE_PAINTED_ART")=="1"
	var missing: PackedStringArray = painted.missing_cosmetics()
	for id: String in painted.PAINTED_IDS:
		var texture: Texture2D = cos.look_texture(id)
		var world: Texture2D = painted.world(id)
		var card: Texture2D = painted.icon(id)
		check(texture==world,"raster-only cosmetic resolver "+id)
		if cos.cosmetic_art_available(id):
			check(world!=null and card!=null and world!=card,"separate painted world and wardrobe art "+id)
			check(world.get_image().detect_alpha()!=Image.ALPHA_NONE,"transparent world sprite "+id)
			hub._try_on(cos.item(id),1)
			check(hub._mirror.look.get(str(cos.item(id).slot),{}).get("id","")==id and hub._mirror.look.get(str(cos.item(id).slot),{}).get("tint",-1)==1,"actual raster preview "+id)
		else:
			var before_preview: Dictionary = hub._preview_look.duplicate(true)
			hub._try_on(cos.item(id),1)
			check(hub._preview_look==before_preview and "Artwork not installed" in hub._preview.text,"missing asset explicitly reported, no fake preview "+id)
			if strict:
				check(false,"required artwork missing "+id)
	for id in ["ribbon_bone_lace","companion_midnight_watch","glow_lunar_requiem"]:
		check(cos.look_texture(id)!=null and cos.wearable_texture(id)==null and not cos.cosmetic_art_available(id),"opaque legacy card is list-only "+id)
		var previous: Dictionary = hub._preview_look.duplicate(true)
		hub._try_on(cos.item(id))
		check(hub._preview_look==previous,"missing wearable preserves previous look "+id)
	var fx: Node2D = hub._mirror.accessories
	fx.set_look({"id":"ribbon_bone_lace","tint":0},{"id":"companion_midnight_watch","tint":0},{"id":"wings_nocturne","tint":0},{})
	check(fx.head==null and fx.companion==null,"opaque legacy images cannot be attached even through direct look")
	for direction in [1,-1]:
		fx.facing = direction
		fx._update_wings(1.0/60.0,1.0)
		check(is_equal_approx(float(fx._wing_material.get_shader_parameter("profile_facing")),float(direction)),"wing profile follows facing %d" % direction)
	fx.facing = 1
	hub._mirror.set_look(hub._preview_look)
	var wing_mesh := preload("res://effects/painted_wing_mesh.gd").build(0.34)
	var wing_arrays: Array = wing_mesh.surface_get_arrays(0)
	check(wing_arrays[Mesh.ARRAY_VERTEX].size()==221 and wing_arrays[Mesh.ARRAY_INDEX].size()==1152,"subdivided mesh supports smooth root-pinned bending")
	if fx.wings!=null:
		check(fx._wing_mesh.texture==fx.wings and fx._wing_mesh.mesh!=null,"real painted wing texture and mesh")
	else:
		check(not fx._wing_mesh.visible and fx._wing_mesh.mesh==null,"no fake wings without texture")
	var motion := preload("res://effects/cosmetic_motion.gd")
	var spring := Vector2(0.86,0.0)
	for n in 120:
		spring = motion.spring(spring,1.0,1.0/60.0,92.0,14.0)
	check(absf(spring.x-1.0)<0.01 and absf(spring.y)<0.02,"wing spring converges without instability")
	check(motion.wing_target(Vector2(0,-550),false,true,0.0)>motion.wing_target(Vector2(0,550),false,true,0.0),"wings respond differently to rising and falling")
	var start := Vector2(2,3)
	var finish := Vector2(200,20)
	var bend := motion.chain_bend(start,finish,Vector2(0,180),0.85,0.4)
	check(motion.chain_point(start,finish,bend,0.0)==start and motion.chain_point(start,finish,bend,1.0)==finish,"curved chain endpoints match actual hand and tip")
	check(motion.chain_point(start,finish,bend,0.5).distance_to(start.lerp(finish,0.5))>1.0,"slack chain has visible curvature")
	if fx.trail!=null:
		for n in 180:
			fx._clock += 1.0/60.0
			fx._update_trail(1.0/60.0,1.0)
		check(fx._trail_points.size()>0 and fx._trail_points.size()<=fx.MAX_TRAIL,"preview trail emits bounded moving particles")
		fx.preview_motion = false
		fx.set_motion(Vector2.ZERO,true)
		for n in 120:
			fx._update_trail(1.0/60.0,1.0)
		check(fx._trail_points.is_empty(),"idle trail particles expire without new emission")
	else:
		check(fx._particle_tex==null and fx._trail_points.is_empty(),"no fake trail with missing texture")
	if strict:
		check(missing.is_empty(),"all required painted world and wardrobe pairs installed")
		check(painted.missing_world().is_empty(),"all required raster gameplay artwork installed")
		var petal: Texture2D = painted.particle("trail_rose_petals")
		var dust: Texture2D = painted.particle("trail_moon_dust")
		check(petal!=null and petal.get_size()==Vector2(172,99),"isolated painted petal retains original aspect")
		check(dust!=null and dust.get_size()==Vector2(48,48),"moon dust uses isolated painted star")
		check(painted.particle("trail_rose_petals")==petal,"particle extraction cached")
	else:
		print("RASTER COVERAGE: %d/13 complete pairs; strict installed-art verification requires the PNG pack" % (13-missing.size()))
	hub._close_shop()
	check(cos.owned.size()==before and cos.equipped==equipped and hub._preview_id.is_empty(),"try-on leaves saved wardrobe unchanged")
	var record_path := "user://test_seamstress_spore.cfg"
	var records := StopwatchRecords.new(record_path)
	records.record_clear("lucid_spore_room",8900,false)
	cos.save_path = "user://test_seamstress_crafted_wardrobe.json"
	var rewards: Array[Dictionary] = cos.check_spore_rewards(record_path,"user://test_no_spore_watch.cfg")
	check(rewards.size()==1 and str(rewards[0].id)=="halo_ink_spore","a Spore clear unlocks the correct wardrobe reward")
	check(cos.check_spore_rewards(record_path,"user://test_no_spore_watch.cfg").is_empty(),"Spore unlock does not grant duplicates")
	cos.thread = 15
	hub._try_on(cos.item("halo_ink_spore"),1)
	check(hub._craft_button.visible and not hub._craft_button.disabled,"known tint offers the costed craft button")
	hub._craft_button.pressed.emit()
	check(cos.thread==5 and hub._craft_button.disabled and cos.craft_status("halo_ink_spore",1)=="Already owned","Craft spends Thread once and creates the selected tint")
	print("RESULT %d failures" % failures)
	await preload("res://tests/test_shutdown.gd").finish(self,failures)
