@tool
extends Control
## Original artwork and real Godot buttons are separate layers. Coordinates
## are in the approved painting's native pixel space, uniformly scaled.
signal action_requested(action: String)
const ART_SIZE := Vector2(941,1672)
const SOURCE := preload("res://ui/menu_texture_source.gd")
const FEEDBACK := preload("res://ui/menu_feedback.gd")
const PETALS := preload("res://ui/menu_petals.gd")
const REGIONS := {
	"Start": Rect2(400,540,448,135),
	"Wardrobe": Rect2(350,687,287,120),
	"BestTimes": Rect2(637,687,294,120),
	"Settings": Rect2(370,822,278,125),
	"Shop": Rect2(648,822,283,125),
	"Leave": Rect2(442,995,383,124)
}
@export var approved_art: Texture2D
@export var clean_backdrop: Texture2D
## The complete approved painting is the default, not the inpainted variant.
@export var use_clean_backdrop := false
@export var surround_texture: Texture2D
@export var mist_texture: Texture2D
@export_range(0.0,0.35,0.01) var mist_opacity := 0.13
@export_range(0.0,0.06,0.001) var mist_speed := 0.009
@export var mist_color := Color("c4b5e5")
var available := false
@onready var art := $Art as Control
@onready var mist := $Art/Mist as ColorRect

func _texture(name: String) -> Texture2D:
	return SOURCE.texture(name)

func _ready() -> void:
	var source := approved_art if approved_art!=null else _texture("portrait_approved")
	var backdrop: Texture2D
	if use_clean_backdrop:
		backdrop = clean_backdrop if clean_backdrop!=null else _texture("portrait_backdrop")
	available = source!=null and Vector2(source.get_size())==ART_SIZE
	if not available:
		hide()
		return
	# The approved painting is the only composition. No enlarged/blurred
	# duplicate image behind it, at any viewport aspect ratio.
	$Surround.hide()
	$Surround.texture = null
	# The complete painting retains the original lettering, outlines and fine
	# details between buttons. Atlas overlays use the very same source pixels.
	$Art/Backdrop.texture = backdrop if backdrop!=null and Vector2(backdrop.get_size())==ART_SIZE else source
	art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var noise := mist_texture if mist_texture!=null else _texture("portrait_mist")
	mist.visible = noise!=null
	var material := mist.material.duplicate() as ShaderMaterial
	mist.material = material
	material.set_shader_parameter("mist_texture",noise)
	if not Engine.is_editor_hint():
		PETALS.attach(art)
		var petals := art.get_node_or_null("LivingPetals")
		if petals!=null:
			art.move_child(petals,2)
	for key: String in REGIONS:
		var button := art.get_node(key) as TextureButton
		var piece := AtlasTexture.new()
		piece.atlas = source
		piece.region = REGIONS[key]
		piece.filter_clip = true
		button.texture_normal = piece
		button.texture_hover = piece
		button.texture_pressed = piece
		var glow := ShaderMaterial.new()
		glow.shader = preload("res://ui/portrait_button.gdshader")
		glow.set_shader_parameter("button_size",button.size)
		button.material = glow
		if not Engine.is_editor_hint():
			button.pressed.connect(func() -> void: action_requested.emit(key))
			FEEDBACK.attach(button)
	resized.connect(_layout)
	_layout()
	_update_mist()

func _process(_delta: float) -> void:
	if available and visible:
		_update_mist()

func _update_mist() -> void:
	var material := mist.material as ShaderMaterial
	material.set_shader_parameter("opacity",mist_opacity)
	material.set_shader_parameter("speed",mist_speed)
	material.set_shader_parameter("tint",mist_color)

func _layout() -> void:
	if not available:
		return
	var factor := minf(maxf(1.0,size.x)/ART_SIZE.x,maxf(1.0,size.y)/ART_SIZE.y)
	art.scale = Vector2.ONE*factor
	art.position = (size-ART_SIZE*factor)*0.5

func focus_start() -> void:
	if available:
		$Art/Start.grab_focus()
