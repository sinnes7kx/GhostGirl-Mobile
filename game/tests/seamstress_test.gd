extends SceneTree
var failures := 0
func _initialize() -> void:
	_run.call_deferred()
func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ")+label)
	if not ok: failures += 1
func _run() -> void:
	var cos := root.get_node("Cosmetics")
	var store := root.get_node("Store")
	var hub: Control = load("res://rooms/seamstress.tscn").instantiate()
	root.add_child(hub)
	await process_frame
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
	await process_frame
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
	var painted := preload("res://art/painted_texture_source.gd")
	if OS.get_environment("GHOST_GIRL_REQUIRE_PAINTED_ART")=="1":
		check(painted.missing_world().is_empty(),"all required raster gameplay artwork installed")
		for id: String in painted.PAINTED_IDS:
			var world: Texture2D = painted.world(id)
			var card: Texture2D = painted.icon(id)
			check(world!=null and card!=null and world!=card,"separate painted world and wardrobe art "+id)
			if world!=null:
				check(world.get_image().detect_alpha()!=Image.ALPHA_NONE,"transparent gameplay artwork "+id)
	hub._close_shop()
	check(cos.owned.size()==before and cos.equipped==equipped and hub._preview_id.is_empty(),"try-on leaves saved wardrobe unchanged")
	print("RESULT %d failures" % failures)
	quit(failures)
