@tool
extends Node2D
## Separate world-space painting; never paint walkable platforms into this layer.
const ART_PATH := "res://art/wandering_anchor/clocktower.webp"
const MASONRY := preload("res://art/reflections/masonry.png")
const AREA := Rect2(0,-150,1600,1450)
@export var painting_override: Texture2D
var painting: Texture2D

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	painting = painting_override
	if painting==null and ResourceLoader.exists(ART_PATH,"Texture2D"):
		painting = load(ART_PATH) as Texture2D
	if painting!=null and painting.get_size()!=AREA.size:
		push_warning("Wandering Anchor painting must be 1600 x 1450.")
		painting = null
	queue_redraw()

func _draw() -> void:
	# Keep camera overscan textured and make absent art safe, not a blank room.
	draw_texture_rect(MASONRY,AREA.grow(400.0),true,Color(0.48,0.42,0.54))
	if painting!=null:
		draw_texture_rect(painting,AREA,false)
