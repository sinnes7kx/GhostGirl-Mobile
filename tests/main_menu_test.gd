extends Node
var failures := 0
func _ready() -> void:
	_run.call_deferred()
func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ")+label)
	if not ok:
		failures += 1
func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
func _run() -> void:
	_test_texture_sources()
	await _reference_fixture()
	await _settings_reference_fixture()
	await _motion_fixture()
	await _feedback_fixture()
	_test_clean_styles()
	await _landscape_fixture()
	await _editor_settings_fixture()
	var tree := get_tree()
	var menu := load("res://ui/main_menu.tscn").instantiate() as Control
	tree.root.add_child(menu)
	tree.current_scene = menu
	await frames(10)
	check(menu.get_node("Content/Main/First/Wardrobe") is Button and menu.get_node("Content/Main/First/BestTimes") is Button,"native side-by-side wardrobe and best times buttons")
	check(menu.get_node("Backdrop").texture!=null,"real artwork or existing painting fallback loads")
	check(menu.get_node("Content/Main/Start").has_node("EtherealFeedback"),"native buttons use shared feedback")
	if preload("res://ui/menu_texture_source.gd").texture("portrait_approved")!=null:
		check(menu.portrait.available,"installed approved portrait is valid and used")
	if menu.landscape.available:
		check(menu.landscape.visible and not menu.portrait.visible and not menu.main.visible,"only the approved landscape is visible")
		menu.home_art_button("BestTimes").pressed.emit()
	else:
		menu.get_node("Content/Main/First/BestTimes").pressed.emit()
	await frames(5)
	check(menu.times.visible and menu.levels.item_count==StopwatchRecords.ROOMS.size() and menu.board.get_child_count()>=2,"all saved campaign personal bests available")
	if preload("res://ui/menu_texture_source.gd").texture("exact_records")!=null:
		check(menu._reference_records.visible and menu._record_view._rows.get_child_count()==StopwatchRecords.ROOMS.size(),"reference table shows actual campaign levels")
	menu.get_node("Content/Times/Tabs/Global").pressed.emit()
	await frames(4)
	check(menu._global and menu.daily.visible and menu.board.get_child_count()>0,"daily global view never invents leaderboard entries")
	check(menu.board.get_child(0).get_theme_stylebox("panel") is StyleBoxFlat,"record rows avoid stretched ornament textures")
	menu.get_node("Content/Times/Back").pressed.emit()
	if menu.landscape.available:
		menu.home_art_button("Settings").pressed.emit()
	else:
		menu.get_node("Content/Main/Second/Settings").pressed.emit()
	await frames(3)
	check(menu.settings.visible and not menu.main.visible,"separate settings screen")
	if preload("res://ui/menu_texture_source.gd").texture("exact_settings")!=null:
		check(menu._reference_settings.visible and not menu.get_node("Content").visible,"reference settings replaces generic visuals")
		check(menu._reference_settings.canvas.get_node("MasterSlider") is HSlider,"reference settings has real editable slider")
	var prefs = preload("res://ui/menu_preferences.gd")
	check(menu.get_node("Content/Settings/SFX/Slider").get_theme_stylebox("slider") is StyleBoxTexture,"settings slider is textured")
	check(menu.get_node("Content/Settings/Tutorials/Toggle").has_theme_icon_override("checked"),"tutorial switch uses texture")
	check(menu.get_node("Content/Settings/Tutorials/Toggle").get_theme_icon("unchecked").get_height()<=48 and menu.get_node("Content/Settings/SFX/Slider").get_theme_icon("grabber").get_height()<=44,"textured controls remain compact with or without artwork pack")
	check(menu.levels.get_popup().get_theme_stylebox("panel") is StyleBoxTexture,"leaderboard selector has textured popup")
	var previous: float = prefs.volume("SFX")
	var slider := menu.get_node("Content/Settings/SFX/Slider") as HSlider
	slider.value = 0.42
	check(absf(prefs.volume("SFX")-0.42)<0.001 and absf(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("SFX"))-linear_to_db(0.42))<0.01,"SFX slider changes real audio bus and persists")
	slider.value = previous
	menu.get_node("Content/Settings/Back").pressed.emit()
	if menu.landscape.available:
		menu.home_art_button("Wardrobe").pressed.emit()
	else:
		menu.get_node("Content/Main/First/Wardrobe").pressed.emit()
	await frames(80)
	var hub := tree.current_scene
	check(is_instance_valid(hub) and hub.scene_file_path.ends_with("seamstress.tscn") and not hub._shop.visible and not hub._direct_entry,"Wardrobe leads into the Seamstress's room")
	check(hub._return_path.ends_with("main_menu.tscn"),"parlour returns to menu")
	check(not Controls.scene_veil.active and not tree.paused,"menu-to-parlour scene fade completed")
	hub._open_shop(false)
	check(hub._shop.visible and not hub._store_mode,"and her own cosmetics open from there")
	if preload("res://ui/menu_texture_source.gd").texture("exact_wardrobe_live")!=null:
		check(hub._wardrobe_reference.visible and hub._wardrobe_reference.available,"original wardrobe painting is actually visible")
	tree.current_scene = self
	hub.queue_free()
	await frames(5)
	print("RESULT %d failures" % failures)
	await preload("res://tests/test_shutdown.gd").finish(self,failures)

# Run the real reference-coordinate UI code even on CI's binary-free checkout.
# In-memory test paintings are never shipped or used as game artwork.
func _fixture_texture(dimensions: Vector2i, tint: Color) -> Texture2D:
	var pixels := Image.create_empty(dimensions.x,dimensions.y,false,Image.FORMAT_RGBA8)
	pixels.fill(tint)
	return ImageTexture.create_from_image(pixels)

func _reference_fixture() -> void:
	var reference_script = preload("res://ui/reference_menu.gd")
	var art = preload("res://ui/menu_art.gd")
	var wardrobe = preload("res://ui/wardrobe_menu.tscn").instantiate()
	add_child(wardrobe)
	var actual: Texture2D = art.texture("exact_wardrobe_live")
	var painting: Texture2D = actual if actual!=null else _fixture_texture(Vector2i(1672,941),Color("201924"))
	check(wardrobe.configure_texture(painting),"reference painting configures native coordinates")
	wardrobe.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	wardrobe.size = Vector2(1280,720)
	var cos = preload("res://autoload/cosmetics.gd").new()
	cos.save_path = "user://reference_fixture_wardrobe.json"
	cos.owned.append({"id":"hook_bleeding_heart","tier":2,"tint":1,"wear":0,"shimmer":false,"roll_seed":42})
	var carousel = wardrobe.get_node("Carousel")
	var authored_card := wardrobe.canvas.get_node("CarouselCard0") as Button
	authored_card.position += Vector2(4,3)
	var authored_rect := authored_card.get_rect()
	var authored_strip := wardrobe.canvas.get_node("CarouselBand/Current") as TextureRect
	authored_strip.position.x += 3.0
	var strips: Array[Texture2D] = []
	for i in 5:
		var texture: Texture2D = art.texture("wardrobe_carousel_%d" % i)
		strips.append(texture if texture!=null else _fixture_texture(Vector2i(1185,420),Color(0.1+0.02*i,0.07,0.13)))
	var backing: Texture2D = art.texture("wardrobe_item_backing")
	if backing==null:
		backing = _fixture_texture(Vector2i(250,253),Color("201924"))
	check(carousel.configure(wardrobe,cos,func() -> void: pass,func() -> void: pass,strips,backing),"five reference carousel states load")
	check(carousel._cards[0]==authored_card and authored_card.get_rect()==authored_rect,"authored wardrobe card survives runtime binding")
	check(carousel.category==0 and carousel.selected_index()==-1 and carousel._equip.disabled,"default Hook selected without fake ownership")
	check(not carousel._icon.visible and not carousel._icon_backing.visible,"default Hook keeps original painted card without opaque overlay")
	carousel._cards[0].pressed.emit()
	check(carousel.selected_index()==0 and not carousel._equip.disabled and cos.equipped.is_empty(),"tap previews real owned variant without equipping")
	check(carousel._icon.visible and carousel._icon.texture==cos.hook_texture_for(cos.owned[0]),"selected variant uses transparent hook sprite rather than framed icon")
	carousel._equip.pressed.emit()
	check(int(cos.equipped.get("hook",-1))==0 and carousel._equip.disabled,"equip updates actual cosmetic selection")
	carousel._cards[0].pressed.emit()
	check(carousel.selected_index()<=carousel.LOCKED and carousel._equip.disabled and carousel._state.text=="Not found yet","pieces she has not found follow as previews")
	carousel._equip.pressed.emit()
	check(int(cos.equipped.get("hook",-1))==0 and cos.owned.size()==1,"a preview is neither worn nor given away")
	var seen := 0
	while carousel.selected_index()!=-1 and seen<200:
		seen += 1
		carousel._cards[0].pressed.emit()
	check(carousel.selected_index()==-1,"the previews lead back to the default")
	carousel._equip.pressed.emit()
	check(cos.equipped.is_empty() and cos.owned.size()==1,"default restores appearance but preserves ownership")
	wardrobe.canvas.get_node("Next category").pressed.emit()
	check(carousel.category==1,"right arrow navigates to Spell")
	carousel._cards[1].pressed.emit()
	check(carousel.category==2 and carousel._equip.disabled,"future Halo slot is honestly unavailable")
	for i in 9:
		carousel._rotate(1)
	await frames(20)
	check(carousel._current.position.is_equal_approx(Vector2(3,0)) and is_equal_approx(carousel._current.modulate.a,1.0),"rapid carousel transitions settle without drift")
	wardrobe.queue_free()
	await frames(2)
	cos.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://reference_fixture_wardrobe.json"))
	var reference = reference_script.new()
	add_child(reference)
	var record_art: Texture2D = art.texture("exact_records")
	reference.configure_texture(record_art if record_art!=null else _fixture_texture(Vector2i(1022,986),Color("201924")))
	reference.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	reference.size = Vector2(1280,720)
	var records := StopwatchRecords.new("user://reference_fixture_records.cfg")
	records.record_clear(StopwatchRecords.ROOMS[0],8500,false)
	records.record_clear(StopwatchRecords.ROOMS[1],6300,false)
	var table = preload("res://ui/reference_records.gd").new()
	reference.add_child(table)
	var replayed: Array[String] = []
	table.configure(reference,func() -> void: pass,func() -> void: pass,func(room: String) -> void: replayed.append(room),func() -> void: pass,func() -> void: pass)
	table.show_personal(records)
	check(table._regular==art.font(false) and table._face==art.font() and table._regular!=table._face,"reference table shares stable regular and italic fonts")
	check(table._rows.get_child_count()==StopwatchRecords.ROOMS.size() and table._selected_room==StopwatchRecords.ROOMS[1],"all-level fastest sort uses real stored times")
	table._sort.select(1)
	table._sort.item_selected.emit(1)
	check(table._rows.get_child(0)==table._row_buttons[StopwatchRecords.ROOMS[0]],"campaign order sort works")
	table._level.select(1)
	table._level.item_selected.emit(1)
	check(table._rows.get_child_count()==1 and table._selected_room==StopwatchRecords.ROOMS[0],"level filter selects real room")
	table._replay.pressed.emit()
	check(replayed==[StopwatchRecords.ROOMS[0]],"replay routes to selected room")
	table.show_global_rows([{"name":"Fixture A","ms":9000},{"name":"Fixture B","ms":7000}],"fixture")
	check(table._rows.get_child_count()==2 and table._level.disabled and not table._replay.visible,"global daily service rows remain distinct from campaign")
	table.show_global_status("Online leaderboard not configured","")
	check(table._rows.get_child_count()==0,"offline table never invents leaderboard entries")
	reference.queue_free()
	await frames(2)
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://reference_fixture_records.cfg"))

func _motion_fixture() -> void:
	var page := Control.new()
	add_child(page)
	page.size = Vector2(480,240)
	var slider := HSlider.new()
	slider.max_value = 1.0
	slider.step = 0.01
	var art = preload("res://ui/menu_art.gd")
	art.style_slider(slider)
	page.add_child(slider)
	slider.size = Vector2(290,54)
	var motion = preload("res://ui/menu_slider_motion.gd")
	motion.attach(slider)
	await frames(2)
	var overlay = slider.get_node("RoseMotion")
	slider.value = 0.83
	check(is_equal_approx(slider.value,0.83) and overlay.displayed<0.83,"slider updates real value instantly, only art eases")
	await frames(24)
	check(absf(overlay.displayed-0.83)<0.002,"rose catches up to slider without overshoot")
	slider.hide()
	check(not overlay.is_processing(),"hidden slider animation sleeps")
	slider.show()
	check(overlay.is_processing() and is_equal_approx(overlay.displayed,slider.value),"reopened slider starts at saved value")
	page.hide()
	await frames(2)
	check(not overlay.is_processing(),"hidden ancestor page suspends rose animation")
	slider.value = 0.41
	page.show()
	await frames(2)
	check(overlay.is_processing() and is_equal_approx(overlay.displayed,0.41),"reopening ancestor page restores current rose value")
	var transition = preload("res://ui/menu_motion.gd")
	var first: Tween = transition.reveal(page,null,0.24)
	var second: Tween = transition.reveal(page,first,0.24)
	check(not first.is_valid() and second.is_valid(),"rapid page changes cancel previous transition")
	await frames(20)
	check(is_equal_approx(page.modulate.a,1.0),"shared transition settles fully visible")
	page.queue_free()
	await frames(2)

func _test_texture_sources() -> void:
	var source = preload("res://ui/menu_texture_source.gd")
	var pixels := Image.create_empty(24,16,false,Image.FORMAT_RGBA8)
	pixels.fill(Color("bd8eaa"))
	var bytes := pixels.save_webp_to_buffer(false)
	var file_path := "user://menu_source_fixture.webp"
	var writer := FileAccess.open(file_path,FileAccess.WRITE)
	writer.store_buffer(bytes)
	writer.close()
	var raw_texture: Texture2D = source.texture_from_file(file_path)
	check(raw_texture!=null and raw_texture.get_size()==Vector2(24,16),"unimported WebP source loads at native size")
	var archive_path := "user://menu_source_fixture.zip"
	var zip := ZIPPacker.new()
	check(zip.open(archive_path)==OK,"fixture archive opens")
	zip.start_file("game/art/menu/test.webp")
	zip.write_file(bytes)
	zip.close_file()
	zip.close()
	var packed_texture: Texture2D = source.texture_from_archive(archive_path,"game/art/menu/test.webp")
	check(packed_texture!=null and packed_texture.get_size()==Vector2(24,16),"original pack WebP decodes directly from ZIP")
	check(source.texture_from_archive(archive_path,"game/art/menu/missing.webp")==null,"missing archive member returns no texture")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file_path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(archive_path))
	if OS.get_environment("GHOST_GIRL_REQUIRE_MENU_ART")=="1":
		var missing: PackedStringArray = source.missing_required()
		check(missing.is_empty(),"REQUIRED real menu artwork: "+", ".join(missing))

func _settings_reference_fixture() -> void:
	var source = preload("res://ui/menu_texture_source.gd")
	var reference = preload("res://ui/reference_menu.gd").new()
	add_child(reference)
	var real: Texture2D = source.texture("exact_settings")
	reference.configure_texture(real if real!=null else _fixture_texture(Vector2i(810,941),Color("201924")))
	reference.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	reference.size = Vector2(1280,720)
	var noop := func() -> void: pass
	reference.build_settings(noop,noop,noop)
	await frames(2)
	for key: String in reference._sliders:
		var slider: HSlider = reference._sliders[key]
		check(slider.position.x==350.0 and slider.size.x==343.0,"reference rail geometry "+key)
		if source.texture("slider_rose")!=null:
			check(slider.get_theme_icon("grabber")==source.texture("slider_rose"),"original rose at native resolution "+key)
	var original: bool = reference._toggle.button_pressed
	reference._toggle.button_pressed = true
	check(reference._toggle_text.text=="On" and reference._toggle_text.position.x==599.0,"On label stays clear of right knob")
	reference._toggle.button_pressed = false
	check(reference._toggle_text.text=="Off" and reference._toggle_text.position.x==654.0,"Off label stays clear of left knob")
	reference._toggle.button_pressed = original
	reference.queue_free()
	await frames(2)

func _feedback_fixture() -> void:
	var feedback = preload("res://ui/menu_feedback.gd")
	var parent := Control.new()
	add_child(parent)
	var button := Button.new()
	parent.add_child(button)
	var texture_button := TextureButton.new()
	parent.add_child(texture_button)
	await frames(2)
	check(button.has_node("EtherealFeedback") and texture_button.has_node("EtherealFeedback"),"standard buttons automatically receive shared feedback")
	var effect = button.get_node("EtherealFeedback")
	effect._apply_light(0.76)
	check(is_equal_approx(float((button.material as ShaderMaterial).get_shader_parameter("highlight")),0.76),"flash reaches shader")
	effect._go_dark()
	var glow := func() -> float: return float((button.material as ShaderMaterial).get_shader_parameter("highlight"))
	button.grab_focus()
	button.mouse_entered.emit()
	await frames(30)
	check(is_zero_approx(glow.call()),"neither focus nor pointer lights a button")
	button.button_down.emit()
	await frames(3)
	check(glow.call()>0.3,"a click flashes")
	await frames(40)
	check(is_zero_approx(glow.call()),"the flash is gone while the button is still held")
	feedback.attach(button)
	check(button.get_child_count()==1,"feedback attachment is idempotent")
	for kind in ["hover","confirm","option","veil"]:
		var stream: AudioStream = feedback.sound_for(kind)
		check(stream!=null and stream.get_length()>0.05 and stream.get_length()<1.0,"short ethereal "+kind+" sound available")
	parent.queue_free()
	await frames(2)

func _landscape_fixture() -> void:
	var source = preload("res://ui/menu_texture_source.gd")
	var screen = preload("res://ui/landscape_menu.tscn").instantiate()
	add_child(screen)
	var painting: Texture2D = source.texture("exact_main")
	if painting==null:
		painting = _fixture_texture(Vector2i(1672,941),Color("201924"))
	var edited: TextureButton = screen.get_node("Reference/Canvas/Leave")
	edited.position += Vector2(3,2)
	var edited_rect := edited.get_rect()
	check(screen.configure(painting),"approved landscape coordinate canvas")
	check(screen.art.get_node("Leave")==edited and edited.get_rect()==edited_rect,"scene-owned editable button survives runtime setup")
	screen.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	screen.size = Vector2(1280,720)
	await frames(2)
	check(screen.reference.painting==painting and screen.art.scale.x==screen.art.scale.y,"landscape retains complete source and uniform scale")
	var actions: Array[String] = []
	screen.action_requested.connect(func(action: String) -> void: actions.append(action))
	for key: String in screen.BUTTONS:
		var button := screen.art.get_node(key) as TextureButton
		var crop := button.texture_normal as AtlasTexture
		check(crop.atlas==painting and crop.region==button.get_rect(),"button uses original painted pixels "+key)
		button.pressed.emit()
	check(actions==["Start","Wardrobe","BestTimes","Settings","Shop","Leave"],"all six original hotspots route")
	screen.size = Vector2(2200,720)
	await frames(2)
	check(screen.art.position.x>400.0 and screen.art.scale.x==screen.art.scale.y,"ultrawide centers complete artwork")
	screen.queue_free()
	await frames(2)

func _editor_settings_fixture() -> void:
	var settings_scene := preload("res://ui/settings_menu.tscn").instantiate()
	add_child(settings_scene)
	var slider := settings_scene.get_node("Canvas/MasterSlider") as HSlider
	var value := settings_scene.get_node("Canvas/MasterValue") as Label
	var toggle_label := settings_scene.get_node("Canvas/TutorialsValue") as Label
	slider.position += Vector2(4,3)
	value.position += Vector2(1,2)
	toggle_label.position.x += 8.0
	var slider_rect := slider.get_rect()
	var value_rect := value.get_rect()
	var label_x := toggle_label.position.x
	settings_scene.toggle_off_shift = 48.0
	check(settings_scene.configure("exact_settings"),"editor settings painting loaded")
	settings_scene.build_settings(Callable(),Callable(),Callable())
	check(settings_scene._sliders["Master"]==slider and slider.get_rect()==slider_rect,"authored settings slider survives runtime setup")
	check(settings_scene._values["Master"]==value and value.get_rect()==value_rect,"authored value label survives runtime setup")
	var prefs := preload("res://ui/menu_preferences.gd")
	var old_tutorial := prefs.tutorials()
	settings_scene._toggle.button_pressed = false
	check(toggle_label.position.x==label_x+48.0 and toggle_label.text=="Off","authored toggle label and offset drive live layout")
	settings_scene._toggle.button_pressed = old_tutorial
	var old_volume := prefs.volume("Master")
	slider.value = 0.63
	check(absf(prefs.volume("Master")-0.63)<0.001,"scene-owned settings slider persists volume")
	slider.value = old_volume
	settings_scene.queue_free()
	await frames(2)
	var pause_scene := preload("res://ui/pause_menu.tscn").instantiate()
	add_child(pause_scene)
	var continue_button := pause_scene.get_node("Canvas/Continue") as TextureButton
	continue_button.position += Vector2(4,2)
	var continue_rect := continue_button.get_rect()
	check(pause_scene.configure("exact_pause"),"editor pause painting loaded")
	pause_scene.build_pause(Callable(),Callable(),Callable(),Callable())
	check(pause_scene.canvas.get_node("Continue")==continue_button and continue_button.get_rect()==continue_rect,"authored pause hotspot survives runtime setup")
	pause_scene.queue_free()
	await frames(2)

func _test_clean_styles() -> void:
	var art = preload("res://ui/menu_art.gd")
	var button := Button.new()
	art.style_button(button,art.font())
	check(button.get_theme_stylebox("focus") is StyleBoxEmpty,"button has no duplicate focus rectangle")
	var toggle := CheckButton.new()
	art.style_toggle(toggle,art.font(),true)
	for state in ["normal","hover","pressed","focus","hover_pressed"]:
		check(toggle.get_theme_stylebox(state) is StyleBoxEmpty,"toggle has no "+state+" rectangle")
	for key in ["menu_button","toggle_off","toggle_on"]:
		var source: Texture2D = art.texture(key)
		if source!=null:
			var pixels := source.get_image()
			check(pixels.get_pixel(5,5).a<0.05,"transparent extraction corner "+key)
	button.free()
	toggle.free()
