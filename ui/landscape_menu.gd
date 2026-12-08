extends Control
## The user's 1672x941 approved full painting is the complete title screen.
## Only native hotspots cut from its own source pixels are layered over it.
signal action_requested(action: String)
const SOURCE := preload("res://ui/menu_texture_source.gd")
const REFERENCE := preload("res://ui/reference_menu.gd")
const MIST := preload("res://ui/title_mist.gd")
@export var alternate_painting := false
@export_range(0,60,1) var petal_count := 30
@export var animated_mist := true
const ART_SIZE := Vector2(1672,941)
const BUTTONS := {
	"Start": Rect2(692,224,510,120),
	"Wardrobe": Rect2(596,390,384,100),
	"BestTimes": Rect2(989,390,380,100),
	"Settings": Rect2(692,524,430,112),
	"Shop": Rect2(1158,530,284,100),
	"Leave": Rect2(758,658,430,116),
}
var available := false
var art: Control
var reference: Control
var _buttons: Dictionary = {}

func configure(painting: Texture2D = null) -> bool:
	if painting==null:
		var editor_picture := get_node_or_null("Reference/Canvas/Painting") as TextureRect
		if alternate_painting:
			painting = SOURCE.texture("exact_main_alternate")
		elif editor_picture!=null:
			painting = editor_picture.texture
		else:
			painting = SOURCE.texture("exact_main")
		if painting==null:
			painting = SOURCE.texture("exact_main")
	if painting==null or Vector2(painting.get_size())!=ART_SIZE:
		hide()
		return false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	reference = get_node_or_null("Reference")
	if reference==null:
		reference = REFERENCE.new()
		add_child(reference)
	if not reference.configure_texture(painting):
		return false
	art = reference.canvas
	if animated_mist:
		MIST.attach(art)
	var petals := art.get_node_or_null("LivingPetals")
	if petals!=null:
		petals.set_density(petal_count)
	for key: String in BUTTONS:
		var button: TextureButton = reference.painted_button(key,BUTTONS[key],_activate.bind(key))
		_buttons[key] = button
	_link_focus("Start","Leave","Wardrobe","","")
	_link_focus("Wardrobe","Start","Settings","","BestTimes")
	_link_focus("BestTimes","Start","Shop","Wardrobe","")
	_link_focus("Settings","Wardrobe","Leave","","Shop")
	_link_focus("Shop","BestTimes","Leave","Settings","")
	_link_focus("Leave","Settings","Start","","")
	available = true
	return true

func _activate(key: String) -> void:
	action_requested.emit(key)

func _link_focus(key: String,top: String,bottom: String,left: String,right: String) -> void:
	var button := _buttons[key] as TextureButton
	for spec in [["focus_neighbor_top",top],["focus_neighbor_bottom",bottom],["focus_neighbor_left",left],["focus_neighbor_right",right]]:
		if not String(spec[1]).is_empty():
			button.set(spec[0],NodePath("../"+String(spec[1])))

func focus_start() -> void:
	if available:
		(_buttons["Start"] as TextureButton).grab_focus()
