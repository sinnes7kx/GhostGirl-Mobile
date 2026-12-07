extends Control
## The pack already contains a complete landscape painting and transparent
## rose-metal button artwork. Use them at a single uniform reference scale;
## never enlarge the portrait or stretch a short button's ornament.
signal action_requested(action: String)
const SOURCE := preload("res://ui/menu_texture_source.gd")
const REFERENCE := preload("res://ui/reference_menu.gd")
const ART := preload("res://ui/menu_art.gd")
const FEEDBACK := preload("res://ui/menu_feedback.gd")
const ART_SIZE := Vector2(1672,941)
const BUTTONS := {
	"Start": Rect2(866,320,460,103),
	"Wardrobe": Rect2(689,443,394,88.22),
	"BestTimes": Rect2(1109,443,394,88.22),
	"Settings": Rect2(689,551,394,88.22),
	"Shop": Rect2(1109,551,394,88.22),
	"Leave": Rect2(866,668,460,103),
}
const LABELS := {"Start":"Start","Wardrobe":"Wardrobe","BestTimes":"Best times","Settings":"Settings","Shop":"Shop","Leave":"Leave"}
var available := false
var art: Control
var reference: Control
var _button_art: Texture2D
var _buttons: Dictionary = {}

func configure(painting: Texture2D = null, buttons: Texture2D = null) -> bool:
	if painting==null:
		painting = SOURCE.texture("main_backdrop")
	if buttons==null:
		buttons = SOURCE.texture("menu_button")
	if painting==null or Vector2(painting.get_size())!=ART_SIZE or buttons==null or Vector2(buttons.get_size())!=Vector2(460,103):
		hide()
		return false
	_button_art = buttons
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	reference = REFERENCE.new()
	add_child(reference)
	if not reference.configure_texture(painting):
		return false
	art = reference.canvas
	var crest := SOURCE.texture("pause_crest")
	if crest!=null:
		var ornament := TextureRect.new()
		ornament.texture = crest
		ornament.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ornament.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ornament.mouse_filter = Control.MOUSE_FILTER_IGNORE
		art.add_child(ornament)
		ornament.position = Vector2(963,247)
		ornament.size = Vector2(267,52)
	var title: Label = reference.text_at(Rect2(721,172,750,72),"Ghost Girl",52)
	title.add_theme_color_override("font_color",Color("f1d4e2"))
	for key: String in BUTTONS:
		_make_button(key,BUTTONS[key])
	_link_focus("Start","Leave","Wardrobe","","")
	_link_focus("Wardrobe","Start","Settings","","BestTimes")
	_link_focus("BestTimes","Start","Shop","Wardrobe","")
	_link_focus("Settings","Wardrobe","Leave","","Shop")
	_link_focus("Shop","BestTimes","Leave","Settings","")
	_link_focus("Leave","Settings","Start","","")
	available = true
	return true

func _make_button(key: String,rect: Rect2) -> void:
	var button := TextureButton.new()
	button.name = key
	button.tooltip_text = LABELS[key]
	button.texture_normal = _button_art
	button.texture_pressed = _button_art
	button.texture_hover = _button_art
	button.ignore_texture_size = true
	button.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	button.focus_mode = Control.FOCUS_ALL
	art.add_child(button)
	button.position = rect.position
	button.size = rect.size
	var material := ShaderMaterial.new()
	material.shader = preload("res://ui/portrait_button.gdshader")
	button.material = material
	FEEDBACK.attach(button)
	var label := Label.new()
	label.text = LABELS[key]
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font",ART.font())
	label.add_theme_font_size_override("font_size",34 if key=="Start" or key=="Leave" else 30)
	label.add_theme_color_override("font_color",Color("f2dce8"))
	button.add_child(label)
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	button.pressed.connect(func() -> void: action_requested.emit(key))
	_buttons[key] = button

func _link_focus(key: String,top: String,bottom: String,left: String,right: String) -> void:
	var button := _buttons[key] as TextureButton
	for spec in [["focus_neighbor_top",top],["focus_neighbor_bottom",bottom],["focus_neighbor_left",left],["focus_neighbor_right",right]]:
		if not String(spec[1]).is_empty():
			button.set(spec[0],NodePath("../"+String(spec[1])))

func focus_start() -> void:
	if available:
		(_buttons["Start"] as TextureButton).grab_focus()
