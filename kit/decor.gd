@tool
class_name KitDecor
extends Node2D
## Scenery without collision. Position is the top-left corner of `size`.
enum Kind { WINDOW, COLUMN, ARCH, CANDLES, LACE, MOONSHAFT }
const PAINTED := preload("res://art/painted_surfaces.gd")
const PAINT := preload("res://kit/kit_paint.gd")
@export var kind := Kind.WINDOW:
	set(value):
		kind = value
		queue_redraw()
@export var size := Vector2(192, 320):
	set(value):
		size = value
		queue_redraw()
@export var tint := Color.WHITE:
	set(value):
		tint = value
		queue_redraw()
## Your own picture instead of the painted piece; it fills `size`.
@export var picture: Texture2D:
	set(value):
		picture = value
		queue_redraw()
var _clock := 0.0

func _ready() -> void:
	PAINTED.prepare(self)
	set_process(kind == Kind.CANDLES and not Engine.is_editor_hint())

func _process(delta: float) -> void:
	_clock += delta
	queue_redraw()

func _draw() -> void:
	if picture != null:
		draw_texture_rect(picture, Rect2(Vector2.ZERO, size), false, tint)
		return
	var foot := Vector2(size.x * 0.5, size.y)
	match kind:
		Kind.WINDOW:
			PAINTED._window(self, foot - Vector2(0, 16), size.x * 0.5 - 24.0, size.y - 43.0, Color(0.80, 0.80, 0.98) * tint)
		Kind.COLUMN:
			PAINTED._column(self, foot.x, 0.0, size.y)
			draw_texture_rect(PAINTED.CARVED, Rect2(foot.x - 38.0, 0, 76, 22), false, Color(0.9, 0.85, 0.95) * tint)
		Kind.ARCH:
			PAINTED._textured_arch(self, foot, size.x * 0.5, size.y, PAINTED.CARVED, Color(0.70, 0.64, 0.78) * tint)
			PAINTED._textured_arch(self, foot, size.x * 0.5 - 16.0, size.y - 20.0, PAINTED.MASONRY, Color(0.20, 0.17, 0.27))
			PAINTED._trim(self, foot, size.x * 0.5 - 14.0, size.y - 17.0, Color("ad96b4"), 2.0)
		Kind.CANDLES:
			draw_texture_rect(PAINT.WARM, Rect2(foot.x - size.y * 0.8, -size.y * 0.6, size.y * 1.6, size.y * 1.6), false, Color(1.0, 0.86, 0.72, 0.34))
			draw_texture_rect(PAINT.SCONCE, Rect2(Vector2.ZERO, size), false, tint)
			for wick: Vector2 in [Vector2(0.5, 0.0), Vector2(0.21, 0.205), Vector2(0.79, 0.205)]:
				PAINT.flame(self, wick * size + Vector2(0, 4), _clock, wick.x * 9.0, size.y / 176.0)
		Kind.LACE:
			draw_texture_rect(PAINT.LACE, Rect2(Vector2.ZERO, size), false, Color(0.72, 0.66, 0.80) * tint)
		Kind.MOONSHAFT:
			PAINT.moonshaft(self, size, Color(0.76, 0.76, 1.0) * tint)
