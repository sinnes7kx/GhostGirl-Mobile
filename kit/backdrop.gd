@tool
class_name KitBackdrop
extends Node2D
## The wall behind a chamber. With a picture it fills the area without
## stretching; without one it paints the masonry hall with windows and columns.
const PAINTED := preload("res://art/painted_surfaces.gd")
@export var picture: Texture2D:
	set(value):
		picture = value
		queue_redraw()
@export var tint := Color.WHITE:
	set(value):
		tint = value
		queue_redraw()
## Take the size of the chamber it is in. Turn off to use `size` instead.
@export var fill_chamber := true:
	set(value):
		fill_chamber = value
		queue_redraw()
@export var size := Vector2(1280, 768):
	set(value):
		size = value
		queue_redraw()
@export_group("Painted Hall")
## Floor heights in tiles from the top; each gets a row of windows.
@export var floors := PackedFloat32Array([10.0]):
	set(value):
		floors = value
		queue_redraw()
## Per bay, repeating: "W" window, "-" plain wall.
@export var window_pattern := "":
	set(value):
		window_pattern = value
		queue_redraw()
@export var wall_tint := Color(0.58, 0.53, 0.68):
	set(value):
		wall_tint = value
		queue_redraw()
var _drawn := Vector2.ZERO

func _ready() -> void:
	PAINTED.prepare(self)
	set_process(Engine.is_editor_hint())

func extent() -> Vector2:
	var tiles: Variant = get_parent().get("tiles") if fill_chamber and get_parent() != null else null
	return Vector2(tiles as Vector2i) * 64.0 if tiles is Vector2i else size

func _process(_delta: float) -> void:
	if extent() != _drawn:
		queue_redraw()

func _draw() -> void:
	_drawn = extent()
	var area := Rect2(Vector2.ZERO, _drawn)
	if picture == null:
		var levels := PackedFloat32Array()
		for level in floors:
			levels.append(level * 64.0)
		PAINTED.hall(self, area, levels, wall_tint, Color(0.80, 0.80, 0.98), window_pattern)
		return
	var source := Vector2(picture.get_size())
	var shown := _drawn / maxf(_drawn.x / source.x, _drawn.y / source.y)
	draw_texture_rect_region(picture, area, Rect2((source - shown) * 0.5, shown), tint)
