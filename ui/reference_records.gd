extends Node
## Reference-coordinate leaderboard. Data comes exclusively from existing
## local campaign saves and the daily online service.
const ART := preload("res://ui/menu_art.gd")
const GOTHIC := preload("res://ui/gothic_theme.gd")
const FEEDBACK := preload("res://ui/menu_feedback.gd")
var _reference: Control
var _face: Font
var _regular: Font
var _records: StopwatchRecords
var _global := false
var _level_index := 0
var _sort_index := 0
var _selected_room := ""
var _personal_tab: Button
var _global_tab: Button
var _level: OptionButton
var _sort: OptionButton
var _status: Label
var _rows: VBoxContainer
var _scroll: ScrollContainer
var _replay: Button
var _race: Button
var _daily: Button
var _back: Button
var _row_buttons: Dictionary = {}
var _on_replay: Callable
var _wide := false
var _headings: Array[Label] = []
const COLUMN_EDGES := [0.0,0.10,0.41,0.80,1.0]
static var _records_face: FontVariation
static var _title_face: FontVariation
const ROSE_INK := Color("ebc4cd")
const ROSE_HOVER := Color("ffe0e8")

func _rect(rect: Rect2) -> Rect2:
	if not _wide:
		return rect
	return Rect2(Vector2(555.0,30.0)+rect.position*Vector2(1.05,0.90),rect.size*Vector2(1.05,0.90))

func configure(reference: Control, personal: Callable, global_tab: Callable, replay: Callable, back: Callable, daily: Callable, race: Callable = Callable()) -> void:
	_reference = reference
	_face = ART.font()
	_regular = ART.font(false)
	if _records_face==null:
		var serif := SystemFont.new()
		serif.font_names = PackedStringArray(["EB Garamond","Cormorant Garamond","Garamond","Noto Serif","serif"])
		serif.font_italic = true
		serif.font_weight = 400
		_records_face = FontVariation.new()
		_records_face.base_font = serif
		_records_face.spacing_glyph = 2
		_title_face = _records_face.duplicate() as FontVariation
		_title_face.variation_embolden = -0.18
	_on_replay = replay
	_wide = reference.art_size.x>1400.0
	if _wide:
		var header := Panel.new()
		header.mouse_filter = Control.MOUSE_FILTER_IGNORE
		header.add_theme_stylebox_override("panel",_ornament_box("records_tab_idle",76.0,30.0,Color.WHITE))
		_reference.canvas.add_child(header)
		var bounds := _rect(Rect2(185,23,650,108))
		header.position = bounds.position
		header.size = bounds.size
		var title := _label("Leaderboards",Rect2(185,29,650,108),54)
		title.name = "LeaderboardsTitle"
		ART.style_heading(title,_title_face)
		title.add_theme_constant_override("outline_size",0)
		title.add_theme_constant_override("shadow_outline_size",0)
		title.add_theme_constant_override("shadow_offset_x",1)
		title.add_theme_constant_override("shadow_offset_y",1)
		title.add_theme_color_override("font_color",ROSE_INK)
	_global_tab = _button("Global",Rect2(109,148,310,100),global_tab)
	_personal_tab = _button("My Personal Bests",Rect2(488,148,430,100),personal)
	for tab in [_global_tab,_personal_tab]:
		tab.toggle_mode = true
		tab.add_theme_font_size_override("font_size",30)
	_label("Level:",Rect2(82,250,100,76),28)
	_label("Sort:",Rect2(565,250,85,76),28)
	_level = _dropdown(Rect2(190,250,322,76))
	_sort = _dropdown(Rect2(663.5,250,286,76))
	_sort.add_item("Fastest Time")
	_sort.add_item("Campaign Order")
	_level.item_selected.connect(func(i: int) -> void:
		_level_index = i
		_render_personal())
	_sort.item_selected.connect(func(i: int) -> void:
		_sort_index = i
		_render_personal())
	_status = _label("",Rect2(66,324,890,38),22)
	for heading: String in ["#","Player","Level","Time"]:
		_headings.append(_label(heading,Rect2(71,374,100,56),28))
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_reference.canvas.add_child(_scroll)
	var table_bounds := _rect(Rect2(71,432,880,397))
	_scroll.position = table_bounds.position
	_scroll.size = table_bounds.size
	_rows = VBoxContainer.new()
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rows.add_theme_constant_override("separation",0)
	_scroll.add_child(_rows)
	_rows.resized.connect(_align_headings)
	_scroll.resized.connect(_align_headings)
	_align_headings.call_deferred()
	_replay = _button("Replay level",Rect2(105,849,365,88),_replay_selected)
	_daily = _button("Play daily challenge",Rect2(105,849,365,88),daily)
	_daily.add_theme_font_size_override("font_size",30)
	_back = _button("Back",Rect2(562.5,849,350,88),back)
	ART.style_tree(_scroll,_face)
	if race.is_valid():
		# Three buttons share the footer: same height and lettering, room around every word.
		_replay.text = "Replay"
		_race = _button("Race ghost",Rect2(343,849,326,88),race)
		_place(_replay,Rect2(83,849,240,88))
		_place(_daily,Rect2(218,849,390,88))
		_place(_back,Rect2(689,849,240,88))
		_fit_text([_replay,_race,_back],30)
	_fit_text([_daily],30)
	_fit_text([_global_tab,_personal_tab],30)
	_fit_text([_sort],26,100.0)
	_daily.hide()
	_replay.disabled = true

## The serif differs from device to device: one size for the whole group, small enough that
## every word stays clear of the ornaments at both ends of its frame.
func _fit_text(buttons: Array[Button], px: int, ornaments: float = 128.0) -> void:
	for button in buttons:
		var words: Array[String] = [button.text]
		if button is OptionButton:
			for i in (button as OptionButton).item_count:
				words.append((button as OptionButton).get_item_text(i))
		for word in words:
			while px>16 and _records_face.get_string_size(word,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>button.size.x-ornaments:
				px -= 1
	for button in buttons:
		button.add_theme_font_size_override("font_size",px)

func _label(value: String, rect: Rect2, px: int) -> Label:
	var label := _reference.text_at(_rect(rect),value,px,_records_face) as Label
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.add_theme_color_override("font_color",ROSE_INK)
	return label

func _place(button: Button, rect: Rect2) -> void:
	var bounds := _rect(rect)
	button.position = bounds.position
	button.size = bounds.size

func _button(value: String, rect: Rect2, action: Callable) -> Button:
	var button := Button.new()
	button.text = value
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	ART.style_button(button,_records_face)
	button.add_theme_font_size_override("font_size",34)
	_apply_rose_ink(button)
	for state in ["normal","disabled","hover","pressed","hover_pressed","focus"]:
		var active: bool = state in ["pressed","hover_pressed"]
		var tint := Color(1.0,0.94,1.0,0.55) if state=="disabled" else Color.WHITE
		if state=="focus":
			button.add_theme_stylebox_override(state,StyleBoxEmpty.new())
		else:
			button.add_theme_stylebox_override(state,_ornament_box("records_tab_active" if active else "records_tab_idle",76.0,30.0,tint))
	_reference.canvas.add_child(button)
	var bounds := _rect(rect)
	button.position = bounds.position
	button.size = bounds.size
	button.pressed.connect(action)
	return button

func _apply_rose_ink(button: BaseButton) -> void:
	button.add_theme_color_override("font_color",ROSE_INK)
	button.add_theme_color_override("font_hover_color",ROSE_HOVER)
	button.add_theme_color_override("font_pressed_color",ROSE_HOVER)
	button.add_theme_color_override("font_hover_pressed_color",ROSE_HOVER)
	button.add_theme_color_override("font_focus_color",ROSE_HOVER)
	button.add_theme_color_override("font_disabled_color",Color("b998a7"))

func _ornament_box(texture_name: String, margin_x: float, margin_y: float, tint: Color = Color.WHITE) -> StyleBoxTexture:
	var texture := ART.texture(texture_name)
	if texture==null:
		return GOTHIC.style(GOTHIC.BUTTON,margin_x,margin_y,tint)
	var box := GOTHIC.style(texture,margin_x,margin_y,tint)
	box.content_margin_left = 22.0
	box.content_margin_right = 22.0
	# Optical centering for the italic serif cap-height.
	box.content_margin_top = 16.0
	box.content_margin_bottom = 4.0
	return box

# Native rounded surfaces and live fonts, never screenshots of old controls.
func _surface(active: bool = false) -> StyleBox:
	if active:
		return _ornament_box("records_tab_active",76.0,30.0,Color.WHITE)
	return _ornament_box("records_tab_idle",76.0,30.0,Color.WHITE)

func _dropdown(rect: Rect2) -> OptionButton:
	var option := OptionButton.new()
	ART.style_dropdown(option,_records_face)
	_apply_rose_ink(option)
	option.add_theme_font_size_override("font_size",26)
	option.alignment = HORIZONTAL_ALIGNMENT_CENTER
	option.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var normal := _ornament_box("records_filter",65.0,23.0,Color.WHITE)
	var pressed := _ornament_box("records_tab_active",65.0,23.0,Color.WHITE)
	for frame in [normal,pressed]:
		frame.content_margin_left = 42.0
		frame.content_margin_right = 40.0
	option.add_theme_constant_override("arrow_margin",40)
	for state in ["normal","disabled","hover"]:
		option.add_theme_stylebox_override(state,normal)
	option.add_theme_stylebox_override("pressed",pressed)
	option.add_theme_stylebox_override("hover_pressed",pressed)
	option.add_theme_stylebox_override("focus",StyleBoxEmpty.new())
	_reference.canvas.add_child(option)
	var bounds := _rect(rect)
	option.position = bounds.position
	option.size = bounds.size
	return option

func _set_tabs() -> void:
	for tab in [_global_tab,_personal_tab]:
		var selected: bool = (tab==_global_tab)==_global
		tab.set_pressed_no_signal(selected)
		tab.add_theme_font_size_override("font_size",34)
		_apply_rose_ink(tab)
		for state in ["normal","hover","pressed","hover_pressed","disabled"]:
			tab.add_theme_stylebox_override(state,_surface(selected or state in ["pressed","hover_pressed"]))
		tab.add_theme_stylebox_override("focus",StyleBoxEmpty.new())
	_replay.visible = not _global
	if is_instance_valid(_race):
		_race.visible = not _global
	_daily.visible = _global

func show_personal(records: StopwatchRecords) -> void:
	_records = records
	_global = false
	_set_tabs()
	_level.clear()
	_level.add_theme_font_size_override("font_size",26)
	_level.add_item("All Levels")
	for name_of_room: String in StopwatchRecords.NAMES:
		_level.add_item(name_of_room)
	_level.select(clampi(_level_index,0,_level.item_count-1))
	_level.disabled = false
	_sort.disabled = false
	_sort.select(_sort_index)
	_render_personal()

func _clear_rows() -> void:
	_row_buttons.clear()
	for child in _rows.get_children():
		_rows.remove_child(child)
		child.queue_free()
	_scroll.scroll_vertical = 0
	_align_headings.call_deferred()

func _render_personal() -> void:
	if _global or _records==null:
		return
	_clear_rows()
	var entries: Array[Dictionary] = []
	for i in StopwatchRecords.ROOMS.size():
		if _level_index>0 and i!=_level_index-1:
			continue
		var room: String = StopwatchRecords.ROOMS[i]
		var entry := _records.entry(room)
		entries.append({"room":room,"level":StopwatchRecords.NAMES[i],"ms":int(entry.best),"order":i})
	if _sort_index==0:
		entries.sort_custom(func(a: Dictionary,b: Dictionary) -> bool:
			var ams := int(a.ms) if int(a.ms)>0 else 2147483647
			var bms := int(b.ms) if int(b.ms)>0 else 2147483647
			return int(a.order)<int(b.order) if ams==bms else ams<bms)
	var selection_exists := false
	for entry in entries:
		if str(entry.room)==_selected_room:
			selection_exists = true
	if not selection_exists:
		_selected_room = str(entries[0].room) if not entries.is_empty() else ""
	var count := 0
	for entry in entries:
		if int(entry.ms)>0:
			count += 1
		_add_row(str(count) if int(entry.ms)>0 else "—","You",str(entry.level),StopwatchRecords.format_time(int(entry.ms)),str(entry.room))
	_status.text = "Your personal bests" if count>0 else "No recorded times yet"
	_select_room(_selected_room)

func show_global_status(message: String, day: String) -> void:
	_global = true
	_set_tabs()
	_level.clear()
	_level.add_theme_font_size_override("font_size",24)
	_level.add_item("Daily Moon Circuit")
	_level.select(0)
	_level.disabled = true
	_sort.select(0)
	_sort.disabled = true
	_clear_rows()
	_status.text = message+" · "+day if not day.is_empty() else message

func show_global_rows(entries: Array, day: String) -> void:
	show_global_status("Daily Moon Circuit",day)
	var leaders: Array[Dictionary] = []
	for entry in entries:
		if entry is Dictionary and int(entry.get("ms",0))>0:
			leaders.append(entry)
	leaders.sort_custom(func(a: Dictionary,b: Dictionary) -> bool: return int(a.ms)<int(b.ms))
	for i in mini(10,leaders.size()):
		var entry: Dictionary = leaders[i]
		_add_row(str(i+1),str(entry.get("name","Ghost")),"Daily Moon Circuit",StopwatchRecords.format_time(int(entry.ms)),"",i)
	if leaders.is_empty():
		_status.text = "No ranked runs yet · "+day

func _row_style(hovered: bool = false) -> StyleBox:
	if ART.texture("records_row_selected")!=null:
		var tint := Color(0.82,0.64,0.77,0.72) if hovered else Color(0.66,0.49,0.60,0.40)
		return _ornament_box("records_row_selected",38.0,22.0,tint)
	var style := StyleBoxFlat.new()
	style.bg_color = Color("1a1520",0.12 if not hovered else 0.20)
	style.border_color = Color("b895ad",0.18 if not hovered else 0.28)
	style.border_width_bottom = 1
	style.content_margin_left = 10.0
	style.content_margin_right = 10.0
	style.content_margin_top = 2.0
	style.content_margin_bottom = 2.0
	return style

func _selected_row_style() -> StyleBox:
	var texture := ART.texture("records_row_selected")
	if texture==null:
		var fallback := StyleBoxFlat.new()
		fallback.bg_color = Color("34273a",0.72)
		fallback.border_color = Color("e4bed5",0.85)
		fallback.set_border_width_all(2)
		fallback.set_corner_radius_all(12)
		fallback.content_margin_left = 12.0
		fallback.content_margin_right = 12.0
		return fallback
	var box := GOTHIC.style(texture,38.0,22.0,Color.WHITE)
	box.content_margin_left = 12.0
	box.content_margin_right = 12.0
	box.content_margin_top = 4.0
	box.content_margin_bottom = 4.0
	return box

func _add_row(rank: String, player: String, level: String, time: String, room: String, medal: int = -1) -> void:
	var row := Button.new()
	row.custom_minimum_size = Vector2(0,60)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_stylebox_override("normal",_row_style())
	row.add_theme_stylebox_override("disabled",_row_style())
	var selected := _selected_row_style()
	row.add_theme_stylebox_override("pressed",selected)
	row.add_theme_stylebox_override("hover_pressed",selected)
	row.add_theme_stylebox_override("hover",_row_style(true))
	row.add_theme_stylebox_override("focus",StyleBoxEmpty.new())
	_rows.add_child(row)
	var cells := Control.new()
	cells.name = "Cells"
	cells.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(cells)
	cells.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cells.offset_left = 12
	cells.offset_right = -12
	var values := [rank,player,level,time]
	for i in 4:
		var cell := Label.new()
		cell.text = values[i]
		cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		cell.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cell.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		cell.add_theme_font_override("font",_records_face)
		cell.add_theme_font_size_override("font_size",29 if i==1 else (27 if i==2 else 30))
		cell.add_theme_color_override("font_color",ROSE_INK)
		if i==0 and medal>=0 and medal<3:
			cell.add_theme_color_override("font_color",[Color("e3c484"),Color("d4d7e5"),Color("c99c87")][medal])
		cells.add_child(cell)
		cell.anchor_left = COLUMN_EDGES[i]
		cell.anchor_right = COLUMN_EDGES[i+1]
		cell.anchor_top = 0.0
		cell.anchor_bottom = 1.0
		cell.offset_left = 3.0
		cell.offset_right = -3.0
		cell.offset_top = 8.0
		cell.offset_bottom = 0.0
	if room.is_empty():
		row.disabled = true
		row.focus_mode = Control.FOCUS_NONE
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	else:
		row.toggle_mode = true
		row.tooltip_text = level+" · "+time
		_row_buttons[room] = row
		FEEDBACK.attach(row)
		row.pressed.connect(_select_room.bind(room))

func _align_headings() -> void:
	if not is_instance_valid(_rows) or _headings.size()!=4:
		return
	var left := _scroll.position.x+12.0
	var width := maxf(1.0,_scroll.size.x-24.0)
	if _rows.size.x>24.0 and _rows.get_child_count()>0:
		width = _rows.size.x-24.0
	for i in 4:
		var heading := _headings[i]
		heading.position.x = left+width*COLUMN_EDGES[i]+3.0
		heading.size.x = maxf(1.0,width*(COLUMN_EDGES[i+1]-COLUMN_EDGES[i])-6.0)

func _select_room(room: String) -> void:
	_selected_room = room
	for key: String in _row_buttons:
		(_row_buttons[key] as Button).set_pressed_no_signal(key==room)
	_replay.disabled = not StopwatchRecords.ROOMS.has(room)

func _replay_selected() -> void:
	if StopwatchRecords.ROOMS.has(_selected_room):
		_on_replay.call(_selected_room)
