@tool
extends Node2D
## A painted lantern hanging from the node origin on a chain, swaying slowly
## with a flickering glow. Decorative only. Several lanterns with different
## `phase` values read as a draught moving through the hall.
const CHAIN := preload("res://art/weighed_door/chain.png")
const LANTERN := preload("res://art/clockwork_nave/lantern.png")
const GLOW := preload("res://art/clockwork_nave/lantern_glow.png")

@export_range(20.0,600.0,1.0) var chain_length := 160.0:
	set(value):
		chain_length = value
		queue_redraw()
@export_range(0.0,25.0,0.1) var swing_degrees := 4.0
@export_range(1.0,12.0,0.1) var swing_period := 4.2
@export_range(0.0,1.0,0.01) var phase := 0.0
@export_range(0.5,2.5,0.05) var lantern_scale := 1.0:
	set(value):
		lantern_scale = value
		queue_redraw()
@export var glow_color := Color(1.0,0.82,0.62,0.42)
@export var preview_in_editor := false
var _clock := 0.0
var _flicker := 1.0

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_clock = phase * swing_period
	queue_redraw()

func _process(delta: float) -> void:
	if Engine.is_editor_hint() and not preview_in_editor:
		return
	_clock += delta
	rotation = deg_to_rad(swing_degrees) * sin(_clock / swing_period * TAU)
	# Layered sines: an irregular but deterministic candle flicker.
	_flicker = 0.88 + 0.07 * sin(_clock * 7.3 + phase * 11.0) + 0.05 * sin(_clock * 13.1 + phase * 3.0)
	queue_redraw()

func _draw() -> void:
	var link := Vector2(10.0, 46.0)
	draw_texture_rect(CHAIN, Rect2(Vector2(-link.x * 0.5, 0.0), Vector2(link.x, chain_length)), true, Color(0.85, 0.80, 0.9))
	var size := Vector2(34.0, 62.0) * lantern_scale
	var center := Vector2(0.0, chain_length + size.y * 0.5)
	var halo := Vector2(200.0, 180.0) * lantern_scale * (0.95 + 0.1 * _flicker)
	draw_texture_rect(GLOW, Rect2(center - halo * 0.5, halo), false, Color(glow_color, glow_color.a * _flicker))
	draw_texture_rect(LANTERN, Rect2(center - size * 0.5, size), false, Color(_flicker * 1.08, _flicker, _flicker * 0.96))
