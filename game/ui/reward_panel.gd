class_name RewardPanel
extends PanelContainer
## Memory Chest: shows the odds first, then rolls once and reveals the cosmetic honestly.

signal closed

var _body: VBoxContainer
var _result: Dictionary = {}


func _ready() -> void:
	set_anchors_preset(Control.PRESET_CENTER)
	custom_minimum_size = Vector2(560, 0)
	var style := StyleBoxFlat.new()
	style.bg_color = Color("15111a", 0.96)
	style.border_color = Color("b89a7a")
	style.set_border_width_all(2)
	style.set_content_margin_all(28)
	add_theme_stylebox_override("panel", style)
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 10)
	add_child(_body)
	hide()


func open_chest() -> void:
	_clear()
	_title("Memory Chest", Color("f3c7e0"))
	_line("The room is solved. One earned roll. These are the exact odds:", Color("cfc3dc"))
	var odds := Cosmetics.current_odds()
	for t in odds.size():
		_line("%s   %.1f%%" % [Cosmetics.TIER_NAMES[t], odds[t]], Cosmetics.TIER_COLORS[t])
	_line("Pity: Rose+ in %d · Moonlit+ in %d" % [Cosmetics.PITY_ROSE - Cosmetics.rolls_since_rose,
		Cosmetics.PITY_MOONLIT - Cosmetics.rolls_since_moonlit], Color("a99be0"))
	_button("Open the chest", _reveal)
	_center()
	show()


func _reveal() -> void:
	_result = Cosmetics.roll()
	_clear()
	var tier: int = _result.tier
	_title(Cosmetics.TIER_NAMES[tier].to_upper(), Cosmetics.TIER_COLORS[tier])
	_line(Cosmetics.describe(_result), Color("e8dccd"))
	_line("Roll code  %s" % _result.code, Color("b8a9c9"))
	if _result.duplicate:
		_line("Already in your wardrobe: +%d Thread (now %d)." % [Cosmetics.THREAD_PER_DUPLICATE[tier], Cosmetics.thread], Color("cfc3dc"))
	elif Cosmetics.item(_result.id).slot == "dress":
		_button("Wear now", _wear)
	_button("Visit the Parlour", func() -> void: get_tree().change_scene_to_file("res://rooms/seamstress.tscn"))
	_button("Play the room again", func() -> void: closed.emit())
	_center()


func _wear() -> void:
	Cosmetics.equip(Cosmetics.owned.size() - 1)
	closed.emit()


func _clear() -> void:
	for c in _body.get_children():
		c.queue_free()


func _title(text: String, color: Color) -> void:
	var l := _line(text, color)
	l.add_theme_font_size_override("font_size", 34)


func _line(text: String, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_color_override("font_color", color)
	l.add_theme_font_size_override("font_size", 20)
	_body.add_child(l)
	return l


func _button(text: String, action: Callable) -> void:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 64)
	b.add_theme_font_size_override("font_size", 22)
	b.pressed.connect(action)
	_body.add_child(b)


func _center() -> void:
	await get_tree().process_frame
	reset_size()
	position = (get_viewport_rect().size - size) / 2.0
