extends Node
## Opt-in graphical acceptance fixture. Never substitutes synthetic artwork.
const SOURCE := preload("res://ui/menu_texture_source.gd")
var failures := 0
var _folder := ""
func _ready() -> void:
	_run.call_deferred()

func check(ok: bool,label: String) -> void:
	print(("PASS " if ok else "FAIL ")+label)
	if not ok:
		failures += 1

func settle() -> void:
	for i in 32:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw

func capture(label: String) -> void:
	if _folder.is_empty():
		return
	var image := get_viewport().get_texture().get_image()
	check(image!=null and not image.is_empty(),"rendered "+label)
	if image!=null and not image.is_empty():
		check(image.save_png(_folder.path_join(label+".png"))==OK,"saved "+label)

func _run() -> void:
	var missing := SOURCE.missing_required()
	check(missing.is_empty(),"actual approved assets present: "+", ".join(missing))
	if not missing.is_empty():
		await preload("res://tests/test_shutdown.gd").finish(self,1)
		return
	_folder = OS.get_environment("GHOST_GIRL_CAPTURE_DIR")
	if not _folder.is_empty():
		DirAccess.make_dir_recursive_absolute(_folder)
	var menu = load("res://ui/main_menu.tscn").instantiate()
	add_child(menu)
	await settle()
	check(menu.landscape.is_visible_in_tree() and not menu.main.is_visible_in_tree() and not menu.portrait.is_visible_in_tree(),"only approved landscape appears")
	check(menu.landscape.reference.painting==SOURCE.texture("exact_main"),"main uses complete original painting")
	check(menu.landscape.art.has_node("TitleMist"),"layered title mist present")
	for key: String in menu.landscape.BUTTONS:
		var button: TextureButton = menu.landscape._buttons[key]
		var material := button.material as ShaderMaterial
		check(material!=null and bool(material.get_shader_parameter("painted_overlay")),"painted "+key+" highlight does not cover backdrop with opaque crop")
	capture("01_Main")
	menu.home_art_button("Settings").pressed.emit()
	await settle()
	check(menu._reference_settings.is_visible_in_tree() and not menu.get_node("Content").is_visible_in_tree(),"visible approved settings")
	check(menu._reference_settings.scene_file_path=="res://ui/settings_menu.tscn","main uses authored settings scene")
	capture("02_Settings")
	menu._reference_settings.canvas.get_node("Back").pressed.emit()
	menu.home_art_button("BestTimes").pressed.emit()
	await settle()
	check(menu._reference_records.is_visible_in_tree(),"visible approved records")
	capture("03_Best_Times")
	menu.queue_free()
	await get_tree().process_frame
	var room := load("res://rooms/weighed_door.tscn").instantiate() as Room
	add_child(room)
	await settle()
	var hud = room.get_node("HUD")
	hud._open_pause()
	await settle()
	check(hud._exact_pause.is_visible_in_tree() and not hud._pause_canvas.is_visible_in_tree(),"visible approved pause")
	check(hud._exact_pause.scene_file_path=="res://ui/pause_menu.tscn","gameplay uses authored pause scene")
	capture("04_Pause")
	hud._exact_pause.canvas.get_node("Settings").pressed.emit()
	await settle()
	check(hud._exact_settings.is_visible_in_tree() and not hud._pause_canvas.is_visible_in_tree(),"visible approved in-game settings")
	check(hud._exact_settings.scene_file_path=="res://ui/settings_menu.tscn","gameplay reuses authored settings scene")
	capture("05_Pause_Settings")
	hud._close_pause()
	room.queue_free()
	await get_tree().process_frame
	Controls.parlour_entry_mode = "wardrobe"
	var hub = load("res://rooms/seamstress.tscn").instantiate()
	add_child(hub)
	await settle()
	check(hub._wardrobe_reference.is_visible_in_tree() and hub._carousel.available,"visible approved wardrobe carousel")
	check(hub._wardrobe_reference.scene_file_path=="res://ui/wardrobe_menu.tscn","wardrobe renders native authored scene")
	capture("06_Wardrobe")
	hub._open_collection("*")
	await settle()
	check(hub._collection_canvas.is_visible_in_tree() and not hub._wardrobe_reference.is_visible_in_tree(),"visible styled wardrobe collection")
	check(hub._collection_canvas.scene_file_path=="res://ui/wardrobe_collection.tscn","collection renders native authored scene")
	capture("07_Collection")
	print("RESULT %d failures" % failures)
	await preload("res://tests/test_shutdown.gd").finish(self,failures)
