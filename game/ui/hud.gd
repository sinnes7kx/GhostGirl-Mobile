extends CanvasLayer
## Quiet, safe-area aware mobile HUD. No changes to the puzzle controller.

@export_file("*.tscn") var next_room := ""
@export var wing_preview_end := false
@export_group("Level Title")
@export var title_width := 520.0
@export var title_height := 46.0
@export var title_font: Font
@export_range(16,44,1) var title_font_size := 28
@export_range(0.0,1.0,0.05) var title_flash_strength := 0.65
@export_range(0.2,3.0,0.05) var title_flash_seconds := 1.15
@export_group("Transitions")
@export_range(0.05,3.0,0.01) var fade_in_seconds := 0.44
@export_range(0.05,3.0,0.01) var fade_out_seconds := 0.68
@export var fade_color := Color("17121e")
var _restart: Button
var _fade: ColorRect
var _fade_tween: Tween
var _transitioning := false
var _attempt_started_ms := 0
var _records: StopwatchRecords

var touch: TouchControls
var reward: RewardPanel
var _hint: Label
var _title: Label
var _title_plate: PanelContainer
var _title_material: ShaderMaterial
var _title_intro: Tween
var _title_serif := SystemFont.new()
var _bar: PanelContainer
var _pause: Button
var _room_picker: OptionButton
const PREVIEW_NAMES := ["01 · The Weighed Door", "02 · Lantern Bride", "03 · Checkerboard Sacristy", "04 · Second Hand", "05 · Moon-lock Conservatory", "06 · The Long Chain", "07 · The Falling Weight", "08 · The Wandering Anchor", "09 · Hall of Reflections", "10 · Moonwoven Passage", "11 · Cathedral of Borrowed Light", "12 · Reliquary of Echoes", "The Seamstress's Parlour"]
const PREVIEW_PATHS := ["weighed_door", "lantern_bride", "checkerboard_sacristy", "second_hand", "moon_lock", "long_chain", "falling_weight", "wandering_anchor", "hall_of_reflections", "moonwoven_passage", "borrowed_light", "ancient_reliquary", "seamstress"]
var _menu: ColorRect
var _pause_home: VBoxContainer
var _pause_settings: VBoxContainer
var _pause_settings_frame: TextureRect
const MENU_ART := preload("res://ui/menu_art.gd")
const PREFS := preload("res://ui/menu_preferences.gd")
var _room: Room
var _player: Node
var _font := SystemFont.new()
var _settings := ConfigFile.new()
const GOTHIC := preload("res://ui/gothic_theme.gd")
var _show_hints := false
const SETTINGS_PATH := "user://mobile_controls.cfg"

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_room = get_parent() as Room
	_attempt_started_ms = Time.get_ticks_msec()
	_records = StopwatchRecords.new()
	_player = get_parent().get_node_or_null("Player")
	_font.font_names = PackedStringArray(["Georgia", "Noto Serif", "DejaVu Serif", "serif"])
	touch = TouchControls.new()
	add_child(touch)
	_settings.load(SETTINGS_PATH)
	_show_hints = bool(_settings.get_value("touch", "show_hints", false))
	touch.configure(bool(_settings.get_value("touch", "mirrored", false)), float(_settings.get_value("touch", "size", 1.0)), float(_settings.get_value("touch", "opacity", 0.35)))
	_bar = PanelContainer.new()
	_bar.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	add_child(_bar)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	_bar.add_child(row)
	_pause = _button("", 24)
	_pause.icon = GOTHIC.PAUSE
	_pause.expand_icon = true
	_pause.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pause.add_theme_constant_override("icon_max_width", 48)
	for state in ["normal","hover","pressed","disabled","focus"]:
		_pause.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	_pause.custom_minimum_size = Vector2(96, 56)
	_pause.pressed.connect(_open_pause)
	row.add_child(_pause)
	_restart = _button("↻", 29)
	_restart.custom_minimum_size = Vector2(52,52)
	_restart.tooltip_text = "Restart room (R)"
	_restart.pressed.connect(_restart_room)
	row.add_child(_restart)
	_title = _label(_room.room_name if _room else "Ghost Girl", title_font_size)
	_title_serif.font_names = PackedStringArray(["Cormorant Garamond","Garamond","Georgia","Noto Serif","DejaVu Serif","serif"])
	_title_serif.font_italic = true
	_title.add_theme_font_override("font",title_font if title_font!=null else _title_serif)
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
	title_style.content_margin_left = 48.0
	title_style.content_margin_right = 48.0
	title_style.content_margin_top = 2.0
	title_style.content_margin_bottom = 2.0
	_title_plate.add_theme_stylebox_override("panel",title_style)
	_title_material = ShaderMaterial.new()
	_title_material.shader = preload("res://ui/silver_title.gdshader")
	_title_plate.material = _title_material
	row.add_child(_title_plate)
	_title_plate.add_child(_title)
	var right_space := Control.new()
	right_space.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(right_space)
	# An invisible balancing spacer preserves the centered title, without
	# revealing the existence, number or collection state of hidden watches.
	var balance := Control.new()
	balance.name = "TitleBalance"
	balance.custom_minimum_size.x = 160
	balance.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(balance)
	_hint = _label("The Rose Hook reaches what her hands cannot.", 17)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_hint)
	_hint.visible = _show_hints
	_build_pause()
	reward = RewardPanel.new()
	reward.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(reward)
	reward.closed.connect(func() -> void: get_tree().reload_current_scene())
	if _room:
		_room.solved.connect(_on_solved)
	get_viewport().size_changed.connect(_layout)
	_layout()
	_build_fade()
	_play_title_intro()

func _play_title_intro() -> void:
	_title_intro = create_tween()
	_title_intro.tween_interval(fade_in_seconds*0.55)
	_title_intro.tween_method(_title_sweep,-0.5,1.5,title_flash_seconds).set_trans(Tween.TRANS_SINE)
	_title_intro.tween_callback(func() -> void: _title_material.set_shader_parameter("gleam",0.0))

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
	_title_plate.custom_minimum_size.x = clampf(r.size.x-376.0,200.0,title_width)
	_title.add_theme_font_size_override("font_size",clampi(int(title_font_size*minf(1.0,_title_plate.custom_minimum_size.x/maxf(1.0,title_width))),16,title_font_size))
	_bar.position = r.position + Vector2(12, 8)
	_bar.size = Vector2(maxf(100, r.size.x - 24), 64)
	_hint.position = r.position + Vector2(22, 82)
	_hint.size = Vector2(maxf(100, r.size.x - 44), 44)

func _build_pause() -> void:
	_menu = ColorRect.new()
	_menu.color = Color("13101a",0.86)
	_menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_menu)
	var art := MENU_ART.texture("pause_backdrop")
	if art!=null:
		var painting := TextureRect.new()
		painting.texture = art
		painting.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		painting.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		painting.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		painting.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_menu.add_child(painting)
	_pause_settings_frame = TextureRect.new()
	_pause_settings_frame.texture = MENU_ART.texture("settings_frame")
	_pause_settings_frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_pause_settings_frame.stretch_mode = TextureRect.STRETCH_SCALE
	_pause_settings_frame.anchor_left = 0.37 if art!=null else 0.22
	_pause_settings_frame.anchor_right = 0.96 if art!=null else 0.78
	_pause_settings_frame.anchor_top = 0.045
	_pause_settings_frame.anchor_bottom = 0.955
	_pause_settings_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pause_settings_frame.hide()
	_menu.add_child(_pause_settings_frame)
	var area := MarginContainer.new()
	area.anchor_left = 0.39 if art!=null else 0.24
	area.anchor_right = 0.94 if art!=null else 0.76
	area.anchor_top = 0.075
	area.anchor_bottom = 0.925
	for edge in ["left","right","top","bottom"]:
		area.add_theme_constant_override("margin_"+edge,16)
	_menu.add_child(area)
	_pause_home = VBoxContainer.new()
	_pause_home.alignment = BoxContainer.ALIGNMENT_CENTER
	_pause_home.add_theme_constant_override("separation",14)
	area.add_child(_pause_home)
	var title := _label("Paused",38)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font",MENU_ART.font())
	_pause_home.add_child(title)
	_pause_button(_pause_home,"Continue",_close_pause)
	_pause_button(_pause_home,"Settings",_show_pause_settings)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",10)
	_pause_home.add_child(row)
	_pause_button(row,"Wardrobe",_open_parlour.bind("wardrobe"))
	_pause_button(row,"Shop",_open_parlour.bind("shop"))
	_pause_button(_pause_home,"Restart",_restart_room)
	_pause_button(_pause_home,"Leave",func() -> void: _go_to_room("res://ui/main_menu.tscn"))

	_pause_settings = VBoxContainer.new()
	_pause_settings.add_theme_constant_override("separation",10)
	area.add_child(_pause_settings)
	var heading := _label("Settings",32)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_override("font",MENU_ART.font())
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
	var hints := CheckButton.new()
	hints.text = "Puzzle hints"
	hints.button_pressed = _show_hints
	hints.toggled.connect(func(v: bool) -> void: _show_hints = v; _hint.visible = v; _save_settings())
	col.add_child(hints)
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
	_pause_button(_pause_settings,"Back",_show_pause_home)
	_show_pause_home()
	_menu.hide()

func _pause_button(parent: Container,text: String,action: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size.y = 54
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	MENU_ART.style_button(button,MENU_ART.font())
	button.pressed.connect(action)
	parent.add_child(button)

func _show_pause_home() -> void:
	_pause_home.show()
	_pause_settings.hide()
	_pause_settings_frame.hide()

func _show_pause_settings() -> void:
	_pause_home.hide()
	_pause_settings.show()
	_pause_settings_frame.visible = _pause_settings_frame.texture!=null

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
	var was_paused := get_tree().paused
	get_tree().paused = false
	if get_tree().change_scene_to_file(path) != OK:
		get_tree().paused = was_paused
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
	_settings.set_value("touch", "show_hints", _show_hints)
	_settings.save(SETTINGS_PATH)

func _open_pause() -> void:
	if _transitioning or (_room and _room.is_solved):
		return
	touch.release_all()
	touch.hide()
	_show_pause_home()
	_menu.show()
	get_tree().paused = true

func _close_pause() -> void:
	get_tree().paused = false
	_menu.hide()
	touch.show()

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_R:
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
	if not is_instance_valid(_player) or (_room and _room.is_solved):
		return
	touch.spell_enabled = _player.has_method("has_spell_animation") and bool(_player.call("has_spell_animation"))
	if _player.get("carried") != null:
		touch.hand_label = "Throw"
		_hint.text = "Tap the hand to throw · hold to set down"
	else:
		touch.hand_label = "Hand"
		var candidate: Variant = _player.get("candidate")
		if candidate is HookRing:
			_hint.text = "Latch onto the ring · jump to release"
		elif candidate is Crate:
			_hint.text = "Use the Rose Hook to pull the crate"
		else:
			_hint.text = "Follow the light"

	if _room and _room.has_method("puzzle_hint"):
		_hint.text = str(_room.call("puzzle_hint"))

func _build_fade() -> void:
	_fade = ColorRect.new()
	_fade.name = "RoomVeil"
	_fade.color = fade_color
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade)
	_fade.modulate.a = 0.88
	_fade_tween = create_tween()
	_fade_tween.tween_property(_fade,"modulate:a",0.0,fade_in_seconds).set_trans(Tween.TRANS_SINE)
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
	get_tree().paused = false
	get_tree().reload_current_scene()

func completion_destination() -> String:
	if not next_room.is_empty() and ResourceLoader.exists(next_room):
		return next_room
	return "res://rooms/seamstress.tscn"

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
	# Daily mode is not campaign progression: retain its time/result screen.
	if _room and _room.has_method("daily_result"):
		_room.call("daily_result")
		return
	_transitioning = true
	_restart.disabled = true
	if get_tree().current_scene != _room:
		return
	var room_id := _room.scene_file_path.get_file().get_basename()
	_records.record_clear(room_id,maxi(1,Time.get_ticks_msec()-_attempt_started_ms),_room.route_qualified)
	# Room emits its soft completion cue exactly once. Allow it to ring
	# out beneath a quiet dark-violet veil, then load the next room.
	if _fade_tween and _fade_tween.is_valid():
		_fade_tween.kill()
	_fade.show()
	_fade.mouse_filter = Control.MOUSE_FILTER_STOP
	_fade_tween = create_tween()
	_fade_tween.tween_property(_fade,"modulate:a",1.0,fade_out_seconds).set_trans(Tween.TRANS_SINE)
	_fade_tween.tween_callback(func() -> void: _go_to_room(completion_destination()))
