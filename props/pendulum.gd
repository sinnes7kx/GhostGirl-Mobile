@tool
extends Node2D
## A great pendulum hanging from the node origin: a brass rod with a weighted
## bob swinging slowly across a plain backdrop bay. Decorative only. Fits
## gravity/anchor/clock rooms. Several at different `phase` values read as a
## row of clock escapements.
const GLOW := preload("res://art/clockwork_nave/lantern_glow.png")
const WEIGHT := preload("res://art/biome_props/gothic_weight.png")

@export_range(120.0, 1200.0, 1.0) var rod_length := 520.0:
	set(value):
		rod_length = value
		queue_redraw()
@export_range(2.0, 32.0, 0.5) var swing_degrees := 15.0
@export_range(1.5, 10.0, 0.1) var period := 3.4
@export_range(0.0, 1.0, 0.01) var phase := 0.0
@export_range(0.4, 2.5, 0.05) var bob_scale := 1.0:
	set(value):
		bob_scale = value
		queue_redraw()
@export var silver := Color(0.756, 0.776, 0.821, 1.0)
@export var preview_in_editor := false
var _clock := 0.0

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_clock = phase * period
	queue_redraw()

func _process(delta: float) -> void:
	if Engine.is_editor_hint() and not preview_in_editor:
		return
	_clock += delta
	rotation = deg_to_rad(swing_degrees) * sin(_clock / period * TAU)
	queue_redraw()

func _draw() -> void:
	# Pivot bracket at the origin.
	draw_circle(Vector2.ZERO, 14.0, Color(0.18, 0.15, 0.22))
	draw_arc(Vector2.ZERO, 14.0, 0.0, TAU, 24, silver, 2.5, true)
	# Rod.
	var tip := Vector2(0.0, rod_length)
	draw_line(Vector2.ZERO, tip, Color(0.16, 0.13, 0.2), 9.0, true)
	draw_line(Vector2.ZERO, tip, silver, 3.0, true)
	# Bob: the painted weight plus a soft glow so it catches the moonlight.
	var w := Vector2(86.0, 108.0) * bob_scale
	var center := tip + Vector2(0.0, w.y * 0.4)
	draw_texture_rect(GLOW, Rect2(center - w, w * 2.0), false, Color(silver.lerp(Color.WHITE, 0.3), 0.18))
	draw_texture_rect(WEIGHT, Rect2(center - w * 0.5, w), false, Color(0.86, 0.82, 0.9))
