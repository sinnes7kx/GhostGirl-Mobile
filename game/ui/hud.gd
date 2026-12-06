extends CanvasLayer
## Room HUD: title, a one-line hint, touch controls and the Memory Chest.

var touch: TouchControls
var reward: RewardPanel
var _hint: Label


func _ready() -> void:
	var room := get_parent() as Room
	var top := Label.new()
	top.text = room.room_name if room else ""
	top.set_anchors_preset(Control.PRESET_CENTER_TOP)
	top.position.y = 14
	top.add_theme_font_size_override("font_size", 26)
	top.add_theme_color_override("font_color", Color("e8dccd"))
	top.grow_horizontal = Control.GROW_DIRECTION_BOTH
	add_child(top)

	_hint = Label.new()
	_hint.text = "The crate is out of reach… but the Rose Hook isn't.   (Keys: A/D move · Space jump · J hook · K throw, hold K to set down)"
	_hint.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_hint.position.y = 52
	_hint.add_theme_font_size_override("font_size", 16)
	_hint.add_theme_color_override("font_color", Color("b8a9c9"))
	add_child(_hint)

	touch = TouchControls.new()
	add_child(touch)
	reward = RewardPanel.new()
	add_child(reward)
	reward.closed.connect(func() -> void: get_tree().reload_current_scene())
	if room:
		room.solved.connect(_on_solved)


func _on_solved() -> void:
	_hint.hide()
	touch.hide()
	touch.set_process_input(false)
	reward.open_chest()
