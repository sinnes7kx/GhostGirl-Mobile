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
	var records = menu._record_view
	check(menu._reference_records.painting==SOURCE.texture("records_backdrop"),"records uses full landscape painting")
	check(menu._reference_records.art_size==Vector2(1672,941),"records keeps landscape artwork dimensions")
	var portrait_image: Image = SOURCE.texture("records_backdrop").get_image()
	var approved_image: Image = SOURCE.texture("main_backdrop").get_image()
	check(portrait_image.get_data()==approved_image.get_data(),"records uses intact approved character and outer frame")
	for key: String in ["records_tab_active","records_tab_idle","records_filter","records_row_selected"]:
		var ornament_image: Image = SOURCE.texture(key).get_image()
		if ornament_image.is_compressed():
			ornament_image.decompress()
		var extent: Vector2i = ornament_image.get_size()-Vector2i.ONE
		check(ornament_image.get_pixel(0,0).a<0.08 and ornament_image.get_pixel(extent.x,extent.y).a<0.08,"transparent ornament corners: "+key)
	for button: Button in [records._replay,records._back]:
		var bounds: Rect2 = button.get_global_rect()
		check(bounds.size.y>=56 and Rect2(Vector2.ZERO,get_viewport().get_visible_rect().size).encloses(bounds),"large in-bounds footer: "+button.text)
	check(records._personal_tab.get_theme_stylebox("normal").texture==SOURCE.texture("records_tab_active") and records._global_tab.get_theme_stylebox("normal").texture==SOURCE.texture("records_tab_idle"),"selected tab has separate illuminated painted ornament")
	var face := records._replay.get_theme_font("font") as FontVariation
	check(face!=null and face.base_font is SystemFont and (face.base_font as SystemFont).font_italic and face.spacing_glyph==2,"records uses spaced italic serif presentation")
	check(menu._reference_records.canvas.get_node("LeaderboardsTitle").text=="Leaderboards","records page title is Leaderboards")
	for control: BaseButton in [records._global_tab,records._personal_tab,records._level,records._sort,records._replay,records._back]:
		check(control.has_node("EtherealFeedback") and (control.material as ShaderMaterial).shader==preload("res://ui/portrait_button.gdshader"),"shared home-menu interaction shader: "+control.name)
		check(control.get_theme_color("font_color")==Color("ebc4cd"),"shared rose ink: "+control.name)
		check(control.get_theme_stylebox("focus") is StyleBoxEmpty,"no focus rectangle: "+control.name)
	var title: Label = menu._reference_records.canvas.get_node("LeaderboardsTitle")
	var title_face := title.get_theme_font("font") as FontVariation
	check(title_face!=null and (title_face.base_font as SystemFont).font_weight==400 and title_face.variation_embolden<0.0 and title.get_theme_constant("outline_size")==0,"lighter regular-weight Leaderboards title")
	var row: Button = records._rows.get_child(0)
	var cells: Control = row.get_node("Cells")
	for i in 4:
		var cell: Label = cells.get_child(i)
		var heading: Label = records._headings[i]
		check(cell.horizontal_alignment==HORIZONTAL_ALIGNMENT_CENTER and cell.vertical_alignment==VERTICAL_ALIGNMENT_CENTER,"centered table cell: "+heading.text)
		check(absf(cell.get_global_rect().get_center().x-heading.get_global_rect().get_center().x)<1.5,"aligned column heading: "+heading.text)
	check(cells.get_child(1).get_theme_font_size("font_size")==29 and cells.get_child(2).get_theme_font_size("font_size")==27,"player and level names reduced by one font pixel")
	check(records._global_tab.size.x<336.0*1.05 and records._personal_tab.size.x<470.0*1.05 and records._replay.size.x<411.0*1.05 and records._back.size.x<395.0*1.05,"narrower tab and footer frames")
	capture("03_Best_Times")
	# Send native pointer movement through the rendered viewport.
	var hover := InputEventMouseMotion.new()
	hover.position = records._global_tab.get_global_rect().get_center()
	hover.global_position = hover.position
	get_viewport().push_input(hover,true)
	for i in 20:
		await get_tree().process_frame
	var material := records._global_tab.material as ShaderMaterial
	var early_light := float(material.get_shader_parameter("highlight"))
	check(early_light>0.02 and early_light<0.42,"pointer glow eases in (%.3f)" % early_light)
	for i in 35:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	check(records._global_tab.is_hovered(),"leaderboard tab receives pointer hover")
	var hover_light := float(material.get_shader_parameter("highlight"))
	check(hover_light>0.65,"home-menu shader illuminates the hovered leaderboard tab (%.3f)" % hover_light)
	capture("03_Leaderboards_Hover")
	var leave := InputEventMouseMotion.new()
	leave.position = Vector2(15,15)
	leave.global_position = leave.position
	get_viewport().push_input(leave,true)
	records._global_tab.pressed.emit()
	await settle()
	check(records._global_tab.button_pressed and records._daily.visible and not records._replay.visible,"global tab selects real daily board")
	capture("03_Leaderboards_Global")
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
