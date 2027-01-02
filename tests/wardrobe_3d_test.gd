extends Node
## Every cosmetic is in the Wardrobe and can be seen on her in 3D without being granted or worn.
var failures := 0
func _ready() -> void:
	_run.call_deferred()
func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ")+label)
	if not ok: failures += 1

func _touch(stage: Control, at: Vector2, down: bool, twice: bool = false) -> void:
	var touch := InputEventScreenTouch.new()
	touch.position = at
	touch.pressed = down
	touch.double_tap = twice
	stage._gui_input(touch)

func _run() -> void:
	Cosmetics.save_path = "user://test_wardrobe_3d.json"
	Cosmetics.reset()
	var hub: Control = load("res://rooms/seamstress.tscn").instantiate()
	add_child(hub)
	await get_tree().process_frame
	hub._open_shop(false)
	hub._open_collection("*")
	await get_tree().process_frame
	var stage: Control = hub._stage
	check(stage.is_visible_in_tree() and stage.is_processing(),"the collection opens on the 3D view")
	var listed := {}
	for card in hub._cards.get_children():
		listed[card.get_meta("cosmetic")] = card
	for entry: Dictionary in Cosmetics.CATALOG:
		var id := str(entry.id)
		check(listed.has(id),id+" has a card")
		if entry.get("secret",false):
			check((listed[id].get_node("UnknownIcon") as Label).visible and not (listed[id].get_node("Icon") as Control).visible,id+" stays a secret")
			continue
		check(Cosmetics.wardrobe_icon(id)!=null and (listed[id].get_node("Icon") as TextureRect).texture==Cosmetics.wardrobe_icon(id),id+" has its icon")
		hub._reset_preview()
		listed[id].pressed.emit()
		check((listed[id].get_node("Glow") as Control).visible and hub._preview.text.contains(str(entry.name)),id+" is chosen by its card")
		if not Cosmetics.cosmetic_art_available(id):
			check(stage.pieces.is_empty() or stage.pieces.keys()==["hook"],id+" is not faked")
			continue
		check(hub._wear_button.visible and hub._wear_button.disabled,id+" cannot be worn before it is earned")
		var girl: ShaderMaterial = stage._girl
		if not Cosmetics.fits(id,{"skin":""}):
			check(girl.get_shader_parameter("dress")==hub.ATLASES.texture("idle","dress") and hub._notice.text.begins_with(hub.UNFIT),id+" is another figure's and is not drawn on her")
			continue
		match str(entry.slot):
			"dress":
				check(girl.get_shader_parameter("dress")==hub.ATLASES.texture("idle","dress",str(entry.get("outfit",""))) and girl.get_shader_parameter("dress_color")==Cosmetics.dress_color_for({"id":id,"tint":0}),id+" is worn in 3D")
			"hairstyle":
				var layer := "tie" if id=="hair_pigtails" else "hair"
				check(girl.get_shader_parameter(layer)==hub.ATLASES.texture("idle",layer,"hair/"+str(entry.hair)),id+" is worn in 3D")
			"shoes":
				check(girl.get_shader_parameter("use_shoes") and girl.get_shader_parameter("shoes")!=null,id+" is worn in 3D")
			_:
				check(stage.pieces.has(entry.slot) and (stage.pieces[entry.slot] as Node3D).is_inside_tree(),id+" is worn in 3D")
	check(Cosmetics.owned.is_empty() and Cosmetics.equipped.is_empty(),"trying everything on grants and wears nothing")
	var rollable := []
	for tier in Cosmetics.TIER_NAMES.size():
		rollable.append_array(Cosmetics.items_of_tier(tier))
	check(not rollable.any(func(entry: Dictionary) -> bool: return entry.slot=="shoes" and not Cosmetics.SKINS.any(func(figure: Dictionary) -> bool: return hub.ATLASES.has_set(Cosmetics.piece_set(entry.id,figure.id)))),"unfinished shoes are never rolled")
	# wearing through the big button
	Cosmetics._grant_achievement("dress_gothic","test")
	hub._try_on(Cosmetics.item("dress_gothic"))
	check(hub._wear_button.text=="Wear" and not hub._wear_button.disabled,"an owned look can be worn")
	hub._wear_button.pressed.emit()
	check(Cosmetics.worn_instance("dress").get("id","")=="dress_gothic" and hub._wear_button.text=="Take off","Wear wears it")
	hub._wear_button.pressed.emit()
	check(Cosmetics.worn_instance("dress").is_empty(),"Take off takes it off")
	# turning and zooming
	_touch(stage,Vector2(200,200),true)
	var drag := InputEventScreenDrag.new()
	drag.position = Vector2(2200,200)
	drag.relative = Vector2(2000,0)
	stage._gui_input(drag)
	check(stage.touched and (stage.is_modelled() or is_equal_approx(stage.yaw,stage.MAX_YAW)),"a drag turns her, as far as her figure allows")
	hub._reset_preview()
	stage.finish_loading()
	check(stage.is_modelled()==ResourceLoader.exists(stage.MODEL) and stage._painted.visible!=stage.is_modelled(),"her model is used exactly where it is installed")
	hub._try_on(Cosmetics.item("hair_bun"))
	check(not stage.is_modelled() and stage._painted.visible and absf(stage.yaw)<=stage.MAX_YAW+0.001,"a hairstyle without a model is shown on her painted figure")
	hub._reset_preview()
	_touch(stage,Vector2(2200,200),false)
	stage.zoom_by(100.0)
	check(is_equal_approx(stage.distance,stage.NEAR),"the camera never enters her")
	stage.zoom_by(0.001)
	check(is_equal_approx(stage.distance,stage.FAR),"nor loses her")
	_touch(stage,Vector2(200,200),true,true)
	check(not stage.touched and stage.distance<stage.FAR,"a double tap lets go")
	hub._view_button.pressed.emit()
	check(not stage.is_visible_in_tree() and not stage.is_processing() and stage._viewport.render_target_update_mode==SubViewport.UPDATE_DISABLED and hub._mirror.is_visible_in_tree(),"the flat mirror costs no 3D")
	hub._view_button.pressed.emit()
	check(stage.is_processing(),"and back")
	print("RESULT %d failures" % failures)
	await preload("res://tests/test_shutdown.gd").finish(self,failures)
