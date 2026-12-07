extends Node
## Reference-coordinate leaderboard. Data comes exclusively from existing
## local campaign saves and the daily online service.
const ART := preload("res://ui/menu_art.gd")
const FEEDBACK := preload("res://ui/menu_feedback.gd")
var _reference: Control
var _face: Font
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
var _daily: Button
var _row_buttons: Dictionary = {}
var _on_replay: Callable

func configure(reference: Control, personal: Callable, global_tab: Callable, replay: Callable, back: Callable, daily: Callable) -> void:
	_reference = reference
	_face = ART.font()
	_on_replay = replay
	_global_tab = _button("Global",Rect2(179,168,322,82),global_tab)
	_personal_tab = _button("My Personal Bests",Rect2(514,168,343,81),personal)
	for tab in [_global_tab,_personal_tab]:
		tab.toggle_mode = true
		tab.add_theme_font_size_override("font_size",30)
	_label("Level:",Rect2(130,262,102,54),28)
	_label("Sort:",Rect2(568,262,96,54),28)
	_level = _dropdown(Rect2(239,262,274,54))
	_sort = _dropdown(Rect2(670,262,250,54))
	_sort.add_item("Fastest Time")
	_sort.add_item("Campaign Order")
	_level.item_selected.connect(func(i: int) -> void:
		_level_index = i
		_render_personal())
	_sort.item_selected.connect(func(i: int) -> void:
		_sort_index = i
		_render_personal())
	_status = _label("",Rect2(66,326,890,38),22)
	_label("#",Rect2(57,374,88,56),28)
	_label("Player",Rect2(145,374,285,56),28)
	_label("Level",Rect2(430,374,340,56),28)
	_label("Time",Rect2(770,374,185,56),28)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_reference.canvas.add_child(_scroll)
	_scroll.position = Vector2(56,435)
	_scroll.size = Vector2(910,420)
	_rows = VBoxContainer.new()
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rows.add_theme_constant_override("separation",0)
	_scroll.add_child(_rows)
	_replay = _button("Replay level",Rect2(179,865,320,58),_replay_selected)
	_daily = _button("Play daily challenge",Rect2(179,865,320,58),daily)
	_button("Back",Rect2(530,865,320,58),back)
	ART.style_tree(_scroll,_face)
	_daily.hide()
	_replay.disabled = true

func _label(value: String, rect: Rect2, px: int) -> Label:
	var label := _reference.text_at(rect,value,px) as Label
	var font := ART.font()
	font.font_italic = false
	label.add_theme_font_override("font",font)
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	return label

func _button(value: String, rect: Rect2, action: Callable) -> Button:
	var button := Button.new()
	button.text = value
	ART.style_button(button,_face)
	_reference.canvas.add_child(button)
	button.position = rect.position
	button.size = rect.size
	button.pressed.connect(action)
	return button

func _texture_box(asset: String, tint: Color = Color.WHITE) -> StyleBoxTexture:
	var texture: Texture2D = ART.texture(asset)
	if texture==null:
		texture = ART.GOTHIC.BUTTON
	var box := ART.GOTHIC.style(texture,minf(24.0,texture.get_width()*0.22),minf(15.0,texture.get_height()*0.30),tint)
	box.set_content_margin_all(5.0)
	return box

func _dropdown(rect: Rect2) -> OptionButton:
	var option := OptionButton.new()
	ART.style_dropdown(option,_face)
	option.add_theme_font_size_override("font_size",24)
	for state in ["normal","hover","pressed","disabled"]:
		option.add_theme_stylebox_override(state,_texture_box("records_filter"))
	_reference.canvas.add_child(option)
	option.position = rect.position
	option.size = rect.size
	return option

func _set_tabs() -> void:
	for tab in [_global_tab,_personal_tab]:
		var selected: bool = (tab==_global_tab)==_global
		tab.set_pressed_no_signal(selected)
		var art := "records_tab_active" if selected else "records_tab_idle"
		for state in ["normal","hover","pressed","hover_pressed","disabled"]:
			tab.add_theme_stylebox_override(state,_texture_box(art,Color.WHITE if state!="hover" else Color(1.08,1.02,1.08)))
	_replay.visible = not _global
	_daily.visible = _global

func show_personal(records: StopwatchRecords) -> void:
	_records = records
	_global = false
	_set_tabs()
	_level.clear()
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

func _row_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("19141f",0.22)
	style.border_color = Color("a08caa",0.25)
	style.border_width_bottom = 1
	return style

func _add_row(rank: String, player: String, level: String, time: String, room: String, medal: int = -1) -> void:
	var row := Button.new()
	row.custom_minimum_size = Vector2(0,60)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_stylebox_override("normal",_row_style())
	row.add_theme_stylebox_override("disabled",_row_style())
	var selected := _texture_box("records_row_selected")
	row.add_theme_stylebox_override("pressed",selected)
	row.add_theme_stylebox_override("hover_pressed",selected)
	row.add_theme_stylebox_override("hover",selected)
	var focus := _texture_box("records_row_selected")
	focus.draw_center = false
	row.add_theme_stylebox_override("focus",focus)
	_rows.add_child(row)
	var cells := HBoxContainer.new()
	cells.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cells.add_theme_constant_override("separation",0)
	row.add_child(cells)
	cells.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cells.offset_left = 4
	cells.offset_right = -8
	var values := [rank,player,level,time]
	var widths := [88,285,340,175]
	var regular := ART.font()
	regular.font_italic = false
	for i in 4:
		var cell := Label.new()
		cell.text = values[i]
		cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.custom_minimum_size.x = widths[i]
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL if i==2 else Control.SIZE_FILL
		cell.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		cell.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if i!=1 else HORIZONTAL_ALIGNMENT_LEFT
		cell.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		cell.add_theme_font_override("font",regular)
		cell.add_theme_font_size_override("font_size",26 if i!=2 else 24)
		cell.add_theme_color_override("font_color",Color("eee3ec"))
		if i==0 and medal>=0 and medal<3:
			cell.add_theme_color_override("font_color",[Color("e3c484"),Color("d4d7e5"),Color("c99c87")][medal])
		cells.add_child(cell)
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

func _select_room(room: String) -> void:
	_selected_room = room
	for key: String in _row_buttons:
		(_row_buttons[key] as Button).set_pressed_no_signal(key==room)
	_replay.disabled = not StopwatchRecords.ROOMS.has(room)

func _replay_selected() -> void:
	if StopwatchRecords.ROOMS.has(_selected_room):
		_on_replay.call(_selected_room)
