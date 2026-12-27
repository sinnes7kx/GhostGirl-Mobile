class_name RewardPanel
extends PanelContainer
## The plate under a Memory Chest: the exact odds first, then the choice to open it now or later.
## It keeps clear of the chest, which is what she should be looking at.
signal open_pressed
signal keep_pressed
const GOTHIC := preload("res://ui/gothic_theme.gd")
const ART := preload("res://ui/menu_art.gd")
const HAND := preload("res://art/ui/hand.png")
var open_button: Button
var keep_button: Button
var odds_text := ""
var at_top := false               ## when the chest stands low on the screen the plate hangs above it
var _body: VBoxContainer

func _ready() -> void:
	name = "RewardPanel"
	add_theme_stylebox_override("panel", GOTHIC.panel())
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 5)
	add_child(_body)
	get_viewport().size_changed.connect(_place)
	hide()

func offer(source: String, waiting: int, above: bool = false) -> void:
	at_top = above
	_clear()
	var title := _line("Memory Chest" if waiting < 2 else "Memory Chest  ·  %d to open" % waiting, Color("f3c7e0"), 27)
	ART.style_heading(title, ART.font())
	title.add_theme_font_size_override("font_size", 27)
	_line(Cosmetics.chest_reason(source), Color("cfc3dc"), 18)
	var row := HBoxContainer.new()
	row.name = "Odds"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 24)
	_body.add_child(row)
	var odds := Cosmetics.chest_odds(source)
	var parts := PackedStringArray()
	for t in odds.size():
		parts.append("%s %.1f%%" % [Cosmetics.TIER_NAMES[t], odds[t]])
		row.add_child(_label(parts[t], Cosmetics.TIER_COLORS[t], 19))
	odds_text = " · ".join(parts)
	if not source.begins_with(Cosmetics.SHORTCUT_CHEST):
		_line("Rose or better within %d chests, Moonlit or better within %d" % [Cosmetics.PITY_ROSE - Cosmetics.rolls_since_rose, Cosmetics.PITY_MOONLIT - Cosmetics.rolls_since_moonlit], Color("a99be0"), 16)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 64)
	_body.add_child(buttons)
	open_button = _button("Open", buttons)
	open_button.icon = HAND
	open_button.expand_icon = true
	open_button.add_theme_constant_override("icon_max_width", 34)
	open_button.pressed.connect(func() -> void: open_pressed.emit())
	keep_button = _button("Save for later", buttons)
	keep_button.pressed.connect(func() -> void: keep_pressed.emit())
	open_button.focus_neighbor_right = open_button.get_path_to(keep_button)
	keep_button.focus_neighbor_left = keep_button.get_path_to(open_button)
	show()
	_place()

func _clear() -> void:
	for child in _body.get_children():
		_body.remove_child(child)
		child.queue_free()

func _label(text: String, color: Color, size_px: int) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", ART.font(false))
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_size_override("font_size", size_px)
	return label

func _line(text: String, color: Color, size_px: int) -> Label:
	var label := _label(text, color, size_px)
	_body.add_child(label)
	return label

func _button(text: String, row: Container) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(226, 54)
	ART.style_button(button, ART.font())
	button.add_theme_font_size_override("font_size", 22)
	# The painted frame has clear padding at its sides: let it reach past the button.
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var box := button.get_theme_stylebox(state) as StyleBoxTexture
		if box != null:
			box.expand_margin_left = 34.0
			box.expand_margin_right = 34.0
			box.expand_margin_top = 6.0
			box.expand_margin_bottom = 6.0
	row.add_child(button)
	return button

func _place() -> void:
	if not visible:
		return
	reset_size()
	var screen := get_viewport_rect().size
	position = Vector2((screen.x - size.x) * 0.5, 84.0 if at_top else screen.y - size.y - 14.0)
