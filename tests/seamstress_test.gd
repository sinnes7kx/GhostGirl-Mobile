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
	check(hub._cards.get_child_count()>=before,"unowned preview catalogue accessible")
	for slot in ["dress","hook","spell_glow","headpiece","companion"]:
		var count := 0
		for entry: Dictionary in cos.CATALOG:
			if entry.slot==slot:
				count += 1
		check(count>=3,"at least three choices for "+slot)
	for id in ["hook_silver_thorn","hook_moonclasp","glow_rose_spark","glow_pale_wisp","halo_thorn","halo_moon","companion_pale_moth","companion_rose_wisp"]:
		check(cos.look_texture(id)!=null,"imported cosmetic "+id)
		hub._try_on(cos.item(id))
		check(hub._mirror.look.get(str(cos.item(id).slot),{}).get("id","")==id and hub._mirror.body.sprite_frames!=null,"character and cosmetic preview "+id)
	for id in ["wings_pale_moth","wings_nocturne","trail_rose_petals","trail_moon_dust"]:
		check(cos.look_texture(id)!=null,"new wearable asset "+id)
		hub._try_on(cos.item(id),1)
		check(hub._mirror.look.get(str(cos.item(id).slot),{}).get("tint",-1)==1,"tint preview "+id)
	check(hub._mirror.accessories.wings!=null and hub._mirror.accessories.trail!=null,"real layered wings and trail preview")
	var fx: Node2D = hub._mirror.accessories
	check(fx._wing_mesh.texture==fx.wings and fx._wing_mesh.mesh!=null,"continuous painted wing mesh retains the entire original texture")
	var wing_arrays: Array = fx._wing_mesh.mesh.surface_get_arrays(0)
	check(wing_arrays[Mesh.ARRAY_VERTEX].size()==221 and wing_arrays[Mesh.ARRAY_INDEX].size()==1152,"subdivided mesh supports smooth root-pinned bending")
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
	for n in 180:
		fx._clock += 1.0/60.0
		fx._update_trail(1.0/60.0,1.0)
	check(fx._trail_points.size()>0 and fx._trail_points.size()<=fx.MAX_TRAIL,"preview trail emits bounded moving particles")
	fx.preview_motion = false
	fx.set_motion(Vector2.ZERO,true)
	for n in 120:
		fx._update_trail(1.0/60.0,1.0)
	check(fx._trail_points.is_empty(),"idle trail particles expire without new emission")
	var painted := preload("res://art/painted_texture_source.gd")
	if OS.get_environment("GHOST_GIRL_REQUIRE_PAINTED_ART")=="1":
		check(painted.missing_world().is_empty(),"all required raster gameplay artwork installed")
		var petal: Texture2D = painted.particle("trail_rose_petals")
		var dust: Texture2D = painted.particle("trail_moon_dust")
		check(petal!=null and petal.get_size()==Vector2(172,99),"isolated painted petal retains original aspect")
		check(dust!=null and dust.get_size()==Vector2(48,48),"moon dust uses isolated painted star")
		check(painted.particle("trail_rose_petals")==petal,"particle extraction cached")
		for id: String in painted.PAINTED_IDS:
			var world: Texture2D = painted.world(id)
			var card: Texture2D = painted.icon(id)
			check(world!=null and card!=null and world!=card,"separate painted world and wardrobe art "+id)
			if world!=null:
				check(world.get_image().detect_alpha()!=Image.ALPHA_NONE,"transparent gameplay artwork "+id)
	hub._close_shop()
	check(cos.owned.size()==before and cos.equipped==equipped and hub._preview_id.is_empty(),"try-on leaves saved wardrobe unchanged")
	print("RESULT %d failures" % failures)
	await preload("res://tests/test_shutdown.gd").finish(self,failures)
