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
	var tree := get_tree()
	var menu := load("res://ui/main_menu.tscn").instantiate() as Control
	tree.root.add_child(menu)
	tree.current_scene = menu
	await frames(10)
	check(menu.get_node("Content/Main/First/Wardrobe") is Button and menu.get_node("Content/Main/First/BestTimes") is Button,"native side-by-side wardrobe and best times buttons")
	check(menu.get_node("Backdrop").texture!=null,"real artwork or existing painting fallback loads")
	check(menu.get_node("Content/Main/Start").has_node("EtherealFeedback"),"native buttons use shared feedback")
	if ResourceLoader.exists("res://art/menu/portrait_approved.webp"):
		check(menu.portrait.available,"installed approved portrait is valid and used")
	if menu.portrait.available:
		check(menu.portrait.visible and not menu.main.visible,"approved portrait is the actual default main page")
		menu.portrait.art.get_node("BestTimes").pressed.emit()
	else:
		menu.get_node("Content/Main/First/BestTimes").pressed.emit()
	await frames(5)
	check(menu.times.visible and menu.levels.item_count==StopwatchRecords.ROOMS.size() and menu.board.get_child_count()>=2,"all saved campaign personal bests available")
	if ResourceLoader.exists("res://art/menu/exact_records.webp"):
		check(menu._reference_records.visible and menu._record_view._rows.get_child_count()==StopwatchRecords.ROOMS.size(),"reference table shows actual campaign levels")
	menu.get_node("Content/Times/Tabs/Global").pressed.emit()
	await frames(4)
	check(menu._global and menu.daily.visible and menu.board.get_child_count()>0,"daily global view never invents leaderboard entries")
	check(menu.board.get_child(0).get_theme_stylebox("panel") is StyleBoxFlat,"record rows avoid stretched ornament textures")
	menu.get_node("Content/Times/Back").pressed.emit()
	if menu.portrait.available:
		menu.portrait.art.get_node("Settings").pressed.emit()
	else:
		menu.get_node("Content/Main/Second/Settings").pressed.emit()
	await frames(3)
	check(menu.settings.visible and not menu.main.visible,"separate settings screen")
	if ResourceLoader.exists("res://art/menu/exact_settings.webp"):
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
	if menu.portrait.available:
		menu.portrait.art.get_node("Wardrobe").pressed.emit()
	else:
		menu.get_node("Content/Main/First/Wardrobe").pressed.emit()
	await frames(10)
	var hub := tree.current_scene
	check(is_instance_valid(hub) and hub.scene_file_path.ends_with("seamstress.tscn") and hub._shop.visible and not hub._store_mode,"wardrobe opens actual owned cosmetics")
	check(hub._return_path.ends_with("main_menu.tscn"),"parlour returns to menu")
	tree.current_scene = self
	hub.queue_free()
	await frames(5)
	print("RESULT %d failures" % failures)
	await preload("res://tests/test_shutdown.gd").finish(self,failures)
