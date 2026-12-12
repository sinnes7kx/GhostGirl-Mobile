extends CanvasLayer
## Safe-area aware mobile HUD for room controls, introductions, and the stopwatch.

@export_file("*.tscn") var next_room := ""
@export var wing_preview_end := false
@export_enum("spell","conjure") var touch_spell_action := "spell"
@export_group("Level Title")
@export var title_width := 520.0
@export var title_height := 46.0
@export var title_font: Font
@export_range(16,44,1) var title_font_size := 28
@export_range(0.0,1.0,0.05) var title_flash_strength := 0.65
@export_range(0.2,3.0,0.05) var title_flash_seconds := 1.15
@export_range(2.0,3.0,0.1) var title_hold_seconds := 2.5
@export_range(0.2,1.0,0.05) var title_depart_seconds := 0.45
@export_group("Transitions")
@export_range(0.05,3.0,0.01) var fade_in_seconds := 0.44
@export_range(0.05,3.0,0.01) var fade_out_seconds := 0.68
@export var fade_color := Color("17121e")
var _watch_toast: Control
var _watch_tween: Tween
var _restart: Button
var _fade: ColorRect
var _fade_tween: Tween
var _transitioning := false
var _timed_room := ""
var _practice_ticks := 0
var _speed_timer: Label
var _personal_best: Label
var _last_displayed_ms := -1
var _records: StopwatchRecords
const GHOST_RACE := preload("res://progression/ghost_race.gd")
var _race: Node2D

var touch: TouchControls
var reward: RewardPanel
var _hint: Label
var _title: Label
var _title_plate: PanelContainer
var _title_material: ShaderMaterial
var _title_intro: Tween
var _title_departure: Tween
var _title_slot: Control
var _bar: PanelContainer
var _pause: Button
var _room_picker: OptionButton
const PREVIEW_NAMES := ["01 · The Weighed Door", "02 · Lantern Bride", "03 · Checkerboard Sacristy", "04 · Second Hand", "05 · Moon-lock Conservatory", "06 · The Long Chain", "07 · The Falling Weight", "08 · The Wandering Anchor", "09 · Hall of Reflections", "10 · Moonwoven Passage", "11 · Cathedral of Borrowed Light", "12 · Reliquary of Echoes", "The Seamstress's Parlour", "13 · Beyond the Violet Veil", "14 · Echoes of Mycelium", "15 · The Amethyst Hollow", "16 · The Spore Sea"]
const PREVIEW_PATHS := ["weighed_door", "lantern_bride", "checkerboard_sacristy", "second_hand", "moon_lock", "long_chain", "falling_weight", "wandering_anchor", "hall_of_reflections", "moonwoven_passage", "borrowed_light", "ancient_reliquary", "seamstress", "prototypes/lucid_grove", "prototypes/lucid_beam_room", "prototypes/lucid_catapult_room", "prototypes/lucid_spore_room"]
var _menu: ColorRect
var _pause_home: VBoxContainer
var _pause_settings: VBoxContainer
var _pause_settings_frame: TextureRect
var _pause_canvas: Control
var _pause_painting: TextureRect
var _pause_home_art: Texture2D
var _pause_settings_art: Texture2D
var _pause_home_area: MarginContainer
var _pause_settings_area: MarginContainer
var _pause_tween: Tween
const MENU_MOTION := preload("res://ui/menu_motion.gd")
@export_range(0.0,1.0,0.01) var pause_fade_seconds := 0.38
const MENU_ART := preload("res://ui/menu_art.gd")
const REFERENCE := preload("res://ui/reference_menu.gd")
var _exact_pause: Control
var _exact_settings: Control
const PREFS := preload("res://ui/menu_preferences.gd")
var _room: Room
var _player: Node
var _font := SystemFont.new()
var _settings := ConfigFile.new()
const GOTHIC := preload("res://ui/gothic_theme.gd")
const CLOCK_FONT := preload("res://art/fonts/Lora.ttf")
const RESTART_ART := preload("res://art/ui/restart.png")
const HUD_SIDE_WIDTH := 154.0
const TITLE_INSET := 56.0
const SETTINGS_PATH := "user://mobile_controls.cfg"

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_room = get_parent() as Room
	_records = StopwatchRecords.new()
	if _room:
		_timed_room = _room.scene_file_path.get_file().get_basename()
	_player = get_parent().get_node_or_null("Player")
	_font = MENU_ART.font(false)
	touch = TouchControls.new()
	touch.spell_action = touch_spell_action
	add_child(touch)
	if _player is Player:
		touch.hand_gesture_canceled.connect((_player as Player).cancel_hand_gesture)
	_settings.load(SETTINGS_PATH)
	touch.configure(bool(_settings.get_value("touch", "mirrored", false)), float(_settings.get_value("touch", "size", 1.0)), float(_settings.get_value("touch", "opacity", 0.35)))
	_bar = PanelContainer.new()
	_bar.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	add_child(_bar)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	_bar.add_child(row)
	var actions_slot := Control.new()
	actions_slot.custom_minimum_size.x = HUD_SIDE_WIDTH
	actions_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(actions_slot)
	var actions := HBoxContainer.new()
	actions.name = "RoomActions"
	actions.mouse_filter = Control.MOUSE_FILTER_IGNORE
	actions.add_theme_constant_override("separation",7)
	actions_slot.add_child(actions)
	actions.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_pause = _room_action("Pause",GOTHIC.PAUSE,_open_pause)
	actions.add_child(_pause)
	_restart = _room_action("Restart room (F1)",RESTART_ART,_restart_room)
	actions.add_child(_restart)
	_title = _label(_room.room_name if _room else "Ghost Girl", title_font_size)
	_title.add_theme_font_override("font",title_font if title_font!=null else MENU_ART.font())
	_title.add_theme_color_override("font_color",Color("f1eefa"))
	_title.add_theme_color_override("font_shadow_color",Color("211b2e"))
	_title.add_theme_constant_override("shadow_offset_y",2)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var left_space := Control.new()
	left_space.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(left_space)
	_title_plate = PanelContainer.new()
	_title_plate.name = "SilverTitle"
	_title_plate.custom_minimum_size = Vector2(title_width,title_height)
	_title_plate.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_title_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var title_style := GOTHIC.style(GOTHIC.TITLE,55.0,12.0)
	title_style.content_margin_left = TITLE_INSET
	title_style.content_margin_right = TITLE_INSET
	title_style.content_margin_top = 4.0
	title_style.content_margin_bottom = 6.0
	_title_plate.add_theme_stylebox_override("panel",title_style)
	_title_material = ShaderMaterial.new()
	_title_material.shader = preload("res://ui/silver_title.gdshader")
	match _room.biome if _room else "Gothic":
		"Aztec":
			_title_material.set_shader_parameter("plaque_shadow",Color("202e24"))
			_title_material.set_shader_parameter("plaque_metal",Color("eed5a3"))
		"Lucid":
			_title_material.set_shader_parameter("plaque_shadow",Color("28204b"))
			_title_material.set_shader_parameter("plaque_metal",Color("c3eee8"))
	_title_plate.material = _title_material
	# The container owns a stationary slot, not the animated title. This keeps
	# its position independent of layout passes and the pause/restart buttons.
	_title_slot = Control.new()
	_title_slot.name = "TitleSlot"
	_title_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_slot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_title_slot.custom_minimum_size = Vector2(title_width,title_height)
	row.add_child(_title_slot)
	_title_slot.add_child(_title_plate)
	_title_plate.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_title_plate.add_child(_title)
	var right_space := Control.new()
	right_space.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(right_space)
	# Keep the title centered in both timed and untimed rooms.
	var balance := Control.new()
	balance.name = "TitleBalance"
	balance.custom_minimum_size.x = HUD_SIDE_WIDTH
	balance.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(balance)
	if StopwatchRecords.tracks(_timed_room):
		_build_stopwatch(balance)
	# Retain a hidden legacy node for scene compatibility; gameplay is wordless.
	_hint = _label("", 17)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_hint)
	_hint.hide()
	_build_pause()
	reward = RewardPanel.new()
	reward.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(reward)
	reward.closed.connect(func() -> void: Controls.restart_scene())
	if _room:
		_room.solved.connect(_on_solved)
	get_viewport().size_changed.connect(_layout)
	_layout()
	_build_fade()
	_play_title_intro()
	_setup_ghost.call_deferred()

func _room_action(tooltip: String, artwork: Texture2D, action: Callable) -> Button:
	var button := Button.new()
	button.icon = artwork
	button.expand_icon = true
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.custom_minimum_size = Vector2(48,48)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.tooltip_text = tooltip
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_constant_override("icon_max_width",44)
	button.add_theme_color_override("icon_hover_color",Color(1.18,1.10,1.20))
	button.add_theme_color_override("icon_focus_color",Color(1.18,1.10,1.20))
	button.add_theme_color_override("icon_pressed_color",Color(0.82,0.70,0.88))
	for state in ["normal","hover","pressed","disabled","focus","hover_pressed"]:
		button.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	button.pressed.connect(action)
	return button

func _build_stopwatch(slot: Control) -> void:
	var times := VBoxContainer.new()
	times.name = "SpeedrunClock"
	times.mouse_filter = Control.MOUSE_FILTER_IGNORE
	times.add_theme_constant_override("separation",0)
	slot.add_child(times)
	times.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	times.offset_right = -8
	times.offset_top = 5
	_speed_timer = _label("0:00.000",25)
	var digits := FontVariation.new()
	digits.base_font = CLOCK_FONT
	var text_server := TextServerManager.get_primary_interface()
	digits.opentype_features = {text_server.name_to_tag("tnum"): 1}
	_speed_timer.add_theme_font_override("font",digits)
	_speed_timer.add_theme_color_override("font_color",Color("eee5f6"))
	times.add_child(_speed_timer)
	_personal_best = _label("",15)
	_personal_best.add_theme_font_override("font",digits)
	_personal_best.add_theme_color_override("font_color",Color("d4c2aa"))
	times.add_child(_personal_best)
	for label in [_speed_timer,_personal_best]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		label.add_theme_color_override("font_outline_color",Color("14101ee0"))
		label.add_theme_constant_override("outline_size",3)
	_show_personal_best(int(_records.entry(_timed_room).best))

func _show_personal_best(ms: int) -> void:
	_personal_best.text = "Best  " + StopwatchRecords.format_time(ms)

func _show_run_time(ms: int) -> void:
	if ms == _last_displayed_ms:
		return
	_last_displayed_ms = ms
	_speed_timer.text = "0:00.000" if ms == 0 else StopwatchRecords.format_time(ms)

func _run_time_ms() -> int:
	return GhostTape.milliseconds(_race.ticks if is_instance_valid(_race) else _practice_ticks)

func _physics_process(_delta: float) -> void:
	if StopwatchRecords.tracks(_timed_room) and not _room.is_solved and not _transitioning and not get_tree().paused and not Controls.scene_veil.active:
		_practice_ticks += 1

func _setup_ghost() -> void:
	if not is_instance_valid(_room) or not _player is Player:
		return
	var id := _room.scene_file_path.get_file().get_basename()
	if not StopwatchRecords.ROOMS.has(id):
		return
	_race = GHOST_RACE.new()
	_race.name = "GhostRace"
	_race.process_mode = Node.PROCESS_MODE_PAUSABLE
	_room.add_child(_race)
	_race.configure(_player,id,Controls.race_tape)

func _show_race_result(ms: int) -> void:
	var other := GhostTape.milliseconds(int(_race.opponent.ticks))
	var result := ConfirmationDialog.new()
	result.name = "GhostRaceResult"
	result.title = "Ghost race"
	var outcome := "You win" if ms<other else ("A tie" if ms==other else "The echo wins")
	if is_instance_valid(_player):
		GameplayFeedback.play_at(_player, "success" if ms<other else "spell_miss", _player.global_position + Vector2(0, -45), 1.0)
	result.dialog_text = outcome+"\nYour time: "+StopwatchRecords.format_time(ms)+"\nEcho: "+StopwatchRecords.format_time(other)
	result.ok_button_text = "Race again"
	result.cancel_button_text = "Main menu"
	add_child(result)
	result.confirmed.connect(func() -> void: Controls.scene_to(_room.scene_file_path))
	result.canceled.connect(func() -> void: Controls.scene_to("res://ui/main_menu.tscn"))
	result.popup_centered(Vector2i(430,210))

func _play_title_intro() -> void:
	_title_intro = create_tween()
	_title_intro.tween_interval(fade_in_seconds*0.55)
	_title_intro.tween_method(_title_sweep,-0.5,1.5,title_flash_seconds).set_trans(Tween.TRANS_SINE)
	_title_intro.tween_callback(func() -> void: _title_material.set_shader_parameter("gleam",0.0))
	_title_departure = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_STOP)
	_title_departure.tween_interval(title_hold_seconds)
	_title_departure.tween_method(_title_slide,0.0,1.0,title_depart_seconds).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_title_departure.tween_callback(_title_plate.hide)

func _title_slide(progress: float) -> void:
	_title_plate.position.y = -progress * (_title_slot.global_position.y + _title_slot.size.y + 16.0)
	_title_plate.modulate.a = 1.0-progress

func _title_sweep(value: float) -> void:
	_title_material.set_shader_parameter("sweep",value)
	_title_material.set_shader_parameter("gleam",title_flash_strength*sin(clampf((value+0.5)/2.0,0.0,1.0)*PI))

func _label(value: String, size_px: int) -> Label:
	var l := Label.new()
	l.text = value
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font", _font)
	l.add_theme_font_size_override("font_size", size_px)
	l.add_theme_color_override("font_color", Color("e8dccd"))
	return l

func _panel(_fill: Color) -> StyleBoxTexture:
	return GOTHIC.panel()

func _button(value: String, size_px: int = 20) -> Button:
	var b := Button.new()
	b.text = value
	b.custom_minimum_size.y = 48
	b.add_theme_font_override("font", _font)
	b.add_theme_font_size_override("font_size", size_px)
	GOTHIC.apply_button(b)
	return b

func _layout() -> void:
	var r := touch._safe_rect()
	var title_font_face := _title.get_theme_font("font")
	var natural_width := title_font_face.get_string_size(_title.text,HORIZONTAL_ALIGNMENT_LEFT,-1,title_font_size).x + 2.0 * TITLE_INSET + 12.0
	var max_width := minf(title_width,maxf(200.0,r.size.x - 2.0 * HUD_SIDE_WIDTH - 72.0))
	var plate_width := clampf(natural_width,minf(318.0,max_width),max_width)
	var fitted_size := title_font_size
	var text_width := plate_width - 2.0 * TITLE_INSET - 12.0
	while fitted_size > 14 and title_font_face.get_string_size(_title.text,HORIZONTAL_ALIGNMENT_LEFT,-1,fitted_size).x > text_width:
		fitted_size -= 1
	_title_plate.custom_minimum_size.x = plate_width
	_title_slot.custom_minimum_size.x = plate_width
	_title.add_theme_font_size_override("font_size",fitted_size)
	_bar.position = r.position + Vector2(12, 8)
	_bar.size = Vector2(maxf(100, r.size.x - 24), 64)
	_hint.position = r.position + Vector2(22, 82)
	_hint.size = Vector2(maxf(100, r.size.x - 44), 44)
	if is_instance_valid(_watch_toast):
		_watch_toast.position = r.position + r.size * Vector2(0.62,0.86) - Vector2(80,60)

func _build_pause() -> void:
	_menu = ColorRect.new()
	_menu.color = Color("13101a",0.86)
	_menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_menu)
	_pause_canvas = Control.new()
	_pause_canvas.name = "PauseIllustration"
	_pause_canvas.size = Vector2(850,928)
	_pause_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_menu.add_child(_pause_canvas)
	_pause_home_art = MENU_ART.texture("pause_card")
	_pause_settings_art = MENU_ART.texture("settings_card")
	_pause_painting = TextureRect.new()
	_pause_painting.texture = _pause_home_art if _pause_home_art!=null else MENU_ART.backdrop("pause_backdrop")
	_pause_painting.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_pause_painting.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_pause_painting.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pause_painting.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pause_canvas.add_child(_pause_painting)
	_pause_settings_frame = TextureRect.new()
	_pause_settings_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pause_settings_frame.hide()
	_pause_canvas.add_child(_pause_settings_frame)
	_pause_home_area = MarginContainer.new()
	_pause_home_area.position = Vector2(405,166)
	_pause_home_area.size = Vector2(390,590)
	_pause_canvas.add_child(_pause_home_area)
	_pause_settings_area = MarginContainer.new()
	_pause_settings_area.position = Vector2(90,86)
	_pause_settings_area.size = Vector2(670,735)
	_pause_canvas.add_child(_pause_settings_area)
	_menu.resized.connect(_layout_pause)
	_layout_pause()
	_pause_home = VBoxContainer.new()
	_pause_home.alignment = BoxContainer.ALIGNMENT_CENTER
	_pause_home.add_theme_constant_override("separation",22)
	_pause_home_area.add_child(_pause_home)
	var crest := MENU_ART.texture("pause_crest")
	if crest!=null:
		var ornament := TextureRect.new()
		ornament.texture = crest
		ornament.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ornament.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ornament.custom_minimum_size.y = 52.0
		ornament.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_pause_home.add_child(ornament)
	var title := _label("Paused",44)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	MENU_ART.style_heading(title,MENU_ART.font())
	_pause_home.add_child(title)
	_pause_button(_pause_home,"Continue",_close_pause)
	_pause_button(_pause_home,"Settings",_show_pause_settings)
	_pause_button(_pause_home,"Restart",_restart_room)
	_pause_button(_pause_home,"Leave",func() -> void: _go_to_room("res://ui/main_menu.tscn"))
	_pause_button(_pause_home,"Shop",_open_parlour.bind("shop"))

	_pause_settings = VBoxContainer.new()
	_pause_settings.add_theme_constant_override("separation",10)
	_pause_settings_area.add_child(_pause_settings)
	var heading := _label("Settings",32)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	MENU_ART.style_heading(heading,MENU_ART.font())
	_pause_settings.add_child(heading)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_pause_settings.add_child(scroll)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation",8)
	scroll.add_child(col)
	for bus: String in PREFS.BUSES:
		_add_slider(col,bus+" volume",0.0,1.0,PREFS.volume(bus),func(v: float) -> void: PREFS.set_volume(bus,v))
	var tutorials := CheckButton.new()
	tutorials.text = "Tutorials"
	tutorials.button_pressed = PREFS.tutorials()
	tutorials.toggled.connect(func(v: bool) -> void:
		PREFS.set_tutorials(v)
		var hint := _room.get_node_or_null("Crate/IntroHint") if is_instance_valid(_room) else null
		if hint!=null and hint.has_method("set_tutorial_enabled"):
			hint.call("set_tutorial_enabled",v))
	col.add_child(tutorials)
	var mirror := CheckButton.new()
	mirror.text = "Left-handed layout"
	mirror.button_pressed = touch.mirrored
	mirror.toggled.connect(func(v: bool) -> void: touch.configure(v, touch.control_size, touch.idle_opacity); _save_settings())
	col.add_child(mirror)
	_add_slider(col, "Button size", 0.92, 1.2, touch.control_size, func(v: float) -> void: touch.configure(touch.mirrored, v, touch.idle_opacity); _save_settings())
	_add_slider(col, "Idle opacity", 0.35, 1.0, touch.idle_opacity, func(v: float) -> void: touch.configure(touch.mirrored, touch.control_size, v); _save_settings())
	col.add_child(_label("Room preview · development", 16))
	_room_picker = OptionButton.new()
	_room_picker.custom_minimum_size.y = 48
	for i in PREVIEW_NAMES.size():
		_room_picker.add_item(PREVIEW_NAMES[i], i)
		_room_picker.set_item_disabled(i, not ResourceLoader.exists("res://rooms/" + PREVIEW_PATHS[i] + ".tscn"))
	col.add_child(_room_picker)
	var daily := _button("Daily Moon Circuit")
	daily.pressed.connect(func() -> void: _go_to_room("res://rooms/daily_moon_circuit.tscn"))
	col.add_child(daily)
	var open_room := _button("Open selected room")
	open_room.pressed.connect(_open_selected_room)
	col.add_child(open_room)
	var links := HBoxContainer.new()
	links.add_theme_constant_override("separation",14)
	_pause_settings.add_child(links)
	_pause_button(links,"Wardrobe",_open_parlour.bind("wardrobe"))
	_pause_button(links,"Shop",_open_parlour.bind("shop"))
	_pause_button(_pause_settings,"Back",_show_pause_home)
	MENU_ART.style_tree(_pause_settings,MENU_ART.font())
	_exact_pause = preload("res://ui/pause_menu.tscn").instantiate()
	_menu.add_child(_exact_pause)
	if _exact_pause.configure("exact_pause"):
		_exact_pause.build_pause(_close_pause,_show_pause_settings,func() -> void: _go_to_room("res://ui/main_menu.tscn"),_open_parlour.bind("shop"))
	_exact_settings = preload("res://ui/settings_menu.tscn").instantiate()
	_menu.add_child(_exact_settings)
	if _exact_settings.configure("exact_settings",56.0):
		_exact_settings.build_settings(_show_pause_home,_open_parlour.bind("shop"),_open_parlour.bind("wardrobe"),_apply_tutorial,_show_advanced_pause_settings)
	_show_pause_home()
	_menu.hide()

func _pause_button(parent: Container,text: String,action: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size.y = 66
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	MENU_ART.style_button(button,MENU_ART.font())
	button.pressed.connect(action)
	parent.add_child(button)

func _layout_pause() -> void:
	var extent := _menu.size
	var fit := minf(extent.x/850.0,extent.y/928.0)
	_pause_canvas.scale = Vector2.ONE*fit
	_pause_canvas.position = (extent-Vector2(850,928)*fit)*0.5

func _fade_pause_page(page: Control) -> void:
	if _pause_tween!=null and _pause_tween.is_valid():
		_pause_tween.kill()
	page.modulate.a = 1.0
	if not _menu.visible or pause_fade_seconds<=0.0:
		return
	_pause_tween = MENU_MOTION.reveal(page,_pause_tween,pause_fade_seconds,true)

func _show_pause_home() -> void:
	_exact_pause.visible = _exact_pause.available
	_exact_settings.hide()
	_pause_canvas.visible = not _exact_pause.available
	_pause_home_area.show()
	_pause_settings_area.hide()
	_pause_home.show()
	_pause_settings.hide()
	_pause_painting.texture = _pause_home_art if _pause_home_art!=null else MENU_ART.backdrop("pause_backdrop")
	_fade_pause_page(_exact_pause if _exact_pause.available else _pause_home)

func _show_pause_settings() -> void:
	_exact_pause.hide()
	_exact_settings.visible = _exact_settings.available
	_pause_canvas.visible = not _exact_settings.available
	if _exact_settings.available:
		_exact_settings.sync_settings()
	_pause_home_area.hide()
	_pause_settings_area.show()
	_pause_home.hide()
	_pause_settings.show()
	_pause_painting.texture = _pause_settings_art if _pause_settings_art!=null else MENU_ART.backdrop("settings_card")
	_fade_pause_page(_exact_settings if _exact_settings.available else _pause_settings)

func _show_advanced_pause_settings() -> void:
	_exact_settings.hide()
	_pause_canvas.show()
	_pause_settings_area.show()
	_pause_settings.show()
	_fade_pause_page(_pause_settings)

func _apply_tutorial(on: bool) -> void:
	var hint := _room.get_node_or_null("Crate/IntroHint") if is_instance_valid(_room) else null
	if hint!=null and hint.has_method("set_tutorial_enabled"):
		hint.call("set_tutorial_enabled",on)

func _open_parlour(mode: String) -> void:
	Controls.parlour_entry_mode = mode
	_go_to_room("res://rooms/seamstress.tscn")

func _open_selected_room() -> void:
	var index := _room_picker.get_selected_id()
	if index >= 0 and index < PREVIEW_PATHS.size():
		_go_to_room("res://rooms/" + PREVIEW_PATHS[index] + ".tscn")

func _go_to_room(path: String) -> void:
	if not ResourceLoader.exists(path):
		return
	if path == "res://rooms/seamstress.tscn" and get_tree().current_scene != null:
		Controls.parlour_return_path = get_tree().current_scene.scene_file_path
	touch.release_all()
	if not Controls.scene_to(path,fade_out_seconds,fade_in_seconds):
		Controls.parlour_return_path = ""

func _add_slider(col: VBoxContainer, title: String, low: float, high: float, value: float, changed: Callable) -> void:
	col.add_child(_label(title, 18))
	var slider := HSlider.new()
	slider.min_value = low
	slider.max_value = high
	slider.step = 0.01
	slider.value = value
	slider.custom_minimum_size.y = 32
	slider.value_changed.connect(changed)
	col.add_child(slider)

func _save_settings() -> void:
	_settings.set_value("touch", "mirrored", touch.mirrored)
	_settings.set_value("touch", "size", touch.control_size)
	_settings.set_value("touch", "opacity", touch.idle_opacity)
	_settings.save(SETTINGS_PATH)

func _open_pause() -> void:
	if Controls.scene_veil.active or _transitioning or (_room and _room.is_solved):
		return
	touch.release_all()
	touch.hide()
	_show_pause_home()
	_menu.show()
	_layout_pause()
	_fade_pause_page(_exact_pause if _exact_pause.available else _pause_home)
	get_tree().paused = true

func _close_pause() -> void:
	get_tree().paused = false
	_menu.hide()
	touch.show()

func _unhandled_key_input(event: InputEvent) -> void:
	if Controls.scene_veil.active:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_F1:
		var viewport := get_viewport()
		if is_instance_valid(viewport):
			viewport.set_input_as_handled()
		_restart_room()
		return
	if event.is_action_pressed("ui_cancel") and not event.is_echo():
		if _menu.visible:
			if _pause_settings.visible:
				_show_pause_home()
			else:
				_close_pause()
		else:
			_open_pause()
		var viewport := get_viewport()
		if is_instance_valid(viewport):
			viewport.set_input_as_handled()

func _process(_delta: float) -> void:
	if is_instance_valid(_speed_timer) and not _room.is_solved and not _transitioning:
		_show_run_time(_run_time_ms())
	if not is_instance_valid(_player) or (_room and _room.is_solved):
		return
	touch.spell_enabled = bool(_player.get("conjuration_enabled")) if touch_spell_action == "conjure" else (_player.has_method("has_spell_animation") and bool(_player.call("has_spell_animation")))
	# The painted hand icon changes illumination when carrying an object.
	touch.hand_label = "Throw" if _player.get("carried") != null else "Hand"

func _build_fade() -> void:
	_fade = ColorRect.new()
	_fade.name = "RoomVeil"
	_fade.color = fade_color
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade)
	if Controls.scene_veil.active:
		_fade.hide()
		return
	_fade.modulate.a = 1.0
	_fade_tween = create_tween()
	_fade_tween.tween_property(_fade,"modulate:a",0.0,fade_in_seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_fade_tween.tween_callback(_fade.hide)

func _restart_room() -> void:
	if _transitioning or not is_instance_valid(_room):
		return
	# Scene fixtures own their test tree; never reload a test runner.
	if get_tree().current_scene != _room:
		return
	_transitioning = true
	_restart.disabled = true
	_pause.disabled = true
	touch.release_all()
	Controls.scene_to(_room.scene_file_path,0.38,fade_in_seconds)

func completion_destination() -> String:
	if is_instance_valid(_room):
		var id := _room.scene_file_path.get_file().get_basename()
		if StopwatchRecords.ROOMS.has(id):
			return StopwatchRecords.next_scene(id)
	if not next_room.is_empty() and ResourceLoader.exists(next_room):
		return next_room
	return "res://ui/main_menu.tscn"

func _show_achievement_reward(drop: Dictionary, completed: Callable = Callable()) -> void:
	var texture := Cosmetics.wearable_texture(str(drop.get("id","")))
	if texture==null:
		if completed.is_valid():
			completed.call()
		return
	# The real transparent reward painting floats up, without a card or text.
	var reveal := TextureRect.new()
	reveal.name = "AchievementRewardReveal"
	reveal.texture = texture
	reveal.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	reveal.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	reveal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	reveal.modulate = Color(Cosmetics.look_tint(drop),0.0)
	add_child(reveal)
	reveal.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	reveal.offset_left = -102.0
	reveal.offset_right = 102.0
	reveal.offset_top = -80.0
	reveal.offset_bottom = 80.0
	if is_instance_valid(_player):
		GameplayFeedback.play_at(_room,"collect",_player.global_position+Vector2(0,-45),0.8)
	var tween := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_property(reveal,"modulate:a",1.0,0.16)
	tween.parallel().tween_property(reveal,"position:y",reveal.position.y-18.0,0.16)
	tween.tween_interval(0.45)
	tween.tween_property(reveal,"modulate:a",0.0,0.24)
	tween.parallel().tween_property(reveal,"position:y",reveal.position.y-35.0,0.24)
	# A node-bound tween cancels safely when the reveal is freed. Do not
	# suspend a coroutine holding the texture/tween across room teardown.
	tween.bind_node(reveal)
	tween.tween_callback(reveal.queue_free)
	if completed.is_valid():
		tween.tween_callback(completed)


func _on_solved() -> void:
	if _transitioning:
		return
	_hint.hide()
	_pause.disabled = true
	touch.release_all()
	touch.hide()
	touch.set_process_input(false)
	if is_instance_valid(_player):
		_player.set_physics_process(false)
	if is_instance_valid(_speed_timer):
		var finished_ms := maxi(1,_run_time_ms())
		_show_run_time(finished_ms)
		if get_tree().current_scene == _room:
			var prior_best := int(_records.entry(_timed_room).best)
			var result := _records.record_clear(_timed_room,finished_ms,_room.route_qualified)
			_show_personal_best(int(result.best))
			if prior_best == 0 or finished_ms < prior_best:
				_speed_timer.add_theme_color_override("font_color",Color("f6ce8e"))
	# Daily mode is not campaign progression: retain its time/result screen.
	if _room and _room.has_method("daily_result"):
		_room.call("daily_result")
		return
	_transitioning = true
	_restart.disabled = true
	if get_tree().current_scene != _room:
		return
	var race_ms := -1
	var racing := false
	if is_instance_valid(_race):
		race_ms = _race.finish()
		racing = not _race.opponent.is_empty()
	var prestige := Cosmetics.check_prestige_reward(_records.path)
	if not prestige.is_empty():
		_show_achievement_reward(prestige,_finish_campaign_clear.bind(racing,race_ms))
		return
	_finish_campaign_clear(racing,race_ms)

func _finish_campaign_clear(racing: bool, race_ms: int) -> void:
	if racing:
		_show_race_result(race_ms)
		return
	# The persistent veil owns the whole transition, including the next scene.
	_go_to_room(completion_destination())


## First-time secret pickup only; screen-space, not affected by camera movement.
func show_secret_watch() -> void:
	if is_instance_valid(_watch_toast):
		_watch_toast.queue_free()
	if _watch_tween != null and _watch_tween.is_valid():
		_watch_tween.kill()
	var toast := Control.new()
	toast.name = "SecretWatchToast"
	toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast.size = Vector2(160,120)
	toast.pivot_offset = Vector2(80,60)
	add_child(toast)
	_watch_toast = toast
	var r := touch._safe_rect()
	toast.position = r.position + r.size * Vector2(0.62,0.86) - Vector2(80,60)
	var glow := TextureRect.new()
	glow.texture = preload("res://art/effects/moon_glow.tres")
	glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	glow.position = Vector2(8,-18)
	glow.size = Vector2(144,144)
	glow.modulate = Color(1.0,0.76,0.40,0.65)
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast.add_child(glow)
	var icon := TextureRect.new()
	icon.texture = preload("res://art/trophies/stopwatch_gold.png")
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.position = Vector2(32,0)
	icon.size = Vector2(96,96)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast.add_child(icon)
	var caption := _label("Secret discovered",16)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.position = Vector2(0,98)
	caption.size = Vector2(160,22)
	caption.add_theme_color_override("font_color",Color("f8dfaf"))
	caption.add_theme_color_override("font_shadow_color",Color("241a29"))
	caption.add_theme_constant_override("shadow_offset_y",2)
	toast.add_child(caption)
	toast.scale = Vector2.ONE * 0.72
	toast.modulate.a = 0.0
	_watch_tween = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_STOP)
	_watch_tween.tween_property(toast,"modulate:a",1.0,0.22)
	_watch_tween.parallel().tween_property(toast,"scale",Vector2.ONE,0.38).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_watch_tween.tween_interval(2.2)
	_watch_tween.tween_property(toast,"modulate:a",0.0,0.45)
	_watch_tween.parallel().tween_property(toast,"scale",Vector2.ONE*0.94,0.45)
	_watch_tween.tween_callback(toast.queue_free)


## Reuse the engraved title, its reserved layout slot and departure motion.
func show_secret_revealed() -> void:
	if not is_instance_valid(_title_plate):
		return
	if _title_intro != null and _title_intro.is_valid():
		_title_intro.kill()
	if _title_departure != null and _title_departure.is_valid():
		_title_departure.kill()
	_title.text = "Secret revealed!"
	_title.add_theme_color_override("font_color",Color("fff0d9"))
	_title_material.set_shader_parameter("plaque_shadow",Color("462432"))
	_title_material.set_shader_parameter("plaque_metal",Color("f4b998"))
	_title_material.set_shader_parameter("gleam",0.0)
	_title_plate.position.y = 0.0
	_title_plate.modulate.a = 1.0
	_title_plate.show()
	_layout()
	_play_title_intro()
