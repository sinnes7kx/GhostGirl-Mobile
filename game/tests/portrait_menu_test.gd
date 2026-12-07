extends Node
var failures := 0
func _ready() -> void:
	_run.call_deferred()
func check(ok: bool,label: String) -> void:
	print(("PASS " if ok else "FAIL ")+label)
	if not ok:
		failures += 1
func _run() -> void:
	var menu = load("res://ui/portrait_menu.tscn").instantiate()
	# The binary texture pack is installed separately. A same-size fixture
	# exercises layout and input even on a clean code-only checkout.
	if preload("res://ui/menu_texture_source.gd").texture("portrait_approved")==null:
		var pixels := Image.create_empty(941,1672,false,Image.FORMAT_RGBA8)
		pixels.fill(Color("55445f"))
		menu.approved_art = ImageTexture.create_from_image(pixels)
		menu.clean_backdrop = menu.approved_art
		menu.mist_texture = menu.approved_art
	add_child(menu)
	await get_tree().process_frame
	check(menu.available,"portrait scene resolves its textures")
	check(not menu.get_node("Surround").visible and menu.get_node("Surround").texture==null,"no blurred second composition behind approved painting")
	var expected: Texture2D = menu.approved_art if menu.approved_art!=null else menu._texture("portrait_approved")
	check(menu.art.get_node("Backdrop").texture==expected,"complete approved source is rendered without reconstruction")
	menu.size = Vector2(1280,720)
	menu._layout()
	check(is_equal_approx(menu.art.scale.x,menu.art.scale.y) and menu.art.position.x>400.0,"landscape centers whole portrait without stretching")
	menu.size = Vector2(565,1004)
	menu._layout()
	check(is_equal_approx(menu.art.scale.x,menu.art.scale.y) and absf(menu.art.position.x)<1.0,"portrait preserves artwork proportions")
	var actions: Array[String] = []
	menu.action_requested.connect(func(action: String) -> void: actions.append(action))
	for key in menu.REGIONS:
		var button := menu.art.get_node(key) as TextureButton
		check(button.texture_normal is AtlasTexture and button.material is ShaderMaterial,"independent textured button "+str(key))
		button.pressed.emit()
	check(actions==["Start","Wardrobe","BestTimes","Settings","Shop","Leave"],"six distinct actions")
	check(menu.mist.mouse_filter==Control.MOUSE_FILTER_IGNORE and menu.mist.material is ShaderMaterial,"mist never intercepts input")
	print("RESULT %d failures" % failures)
	await preload("res://tests/test_shutdown.gd").finish(self,failures)
