@tool
extends Node2D
## A slow moon-orrery set into a backdrop wall: concentric rings with small
## moons orbiting at different rates, a glowing moon at the hub. Decorative
## only (no collision, no gameplay). Pairs with the painted hall; place it in
## a plain bay (backdrop_window_pattern "-"). Moon theme, not a gear.
const FITTINGS := preload("res://art/fittings.gd")
const GLOW := preload("res://art/clockwork_nave/lantern_glow.png")

@export_range(80.0, 900.0, 1.0) var radius := 300.0:
	set(value):
		radius = value
		queue_redraw()
@export_range(-1.0, 1.0, 0.01) var base_speed := 0.12
@export var ring_tint := Color(0.74, 0.69, 0.86)
@export var moon_tint := Color(0.93, 0.90, 0.99)
@export var preview_in_editor := false
var _clock := 0.0

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	queue_redraw()

func _process(delta: float) -> void:
	if Engine.is_editor_hint() and not preview_in_editor:
		return
	_clock += delta
	queue_redraw()

func _draw() -> void:
	var halo := radius * 0.9
	draw_texture_rect(GLOW, Rect2(Vector2(-halo, -halo), Vector2(halo, halo) * 2.0), false, Color(moon_tint, 0.34))
	# Three armillary rings at slight tilts, each turning at its own rate.
	var rings := [Vector2(radius, radius * 0.34), Vector2(radius * 0.72, radius * 0.72), Vector2(radius * 0.46, radius * 0.9)]
	for i in rings.size():
		var size: Vector2 = rings[i]
		var spin := _clock * base_speed * (1.0 + float(i) * 0.6) * (1.0 if i % 2 == 0 else -1.0)
		FITTINGS.hoop(self, Vector2.ZERO, size, spin * 0.18, Color(ring_tint, 0.85))
		# A moon riding each ring.
		var a := spin * 2.3 + float(i) * 2.1
		var p := Vector2(cos(a) * size.x, sin(a) * size.y).rotated(spin * 0.18)
		var moon_r := radius * (0.07 + 0.02 * float(i))
		draw_texture_rect(GLOW, Rect2(p - Vector2(moon_r, moon_r) * 2.0, Vector2(moon_r, moon_r) * 4.0), false, Color(moon_tint, 0.3))
		FITTINGS.moon(self, p, moon_r, moon_tint)
	var hub := radius * 0.16
	FITTINGS.moon(self, Vector2.ZERO, hub, moon_tint)
	FITTINGS.hoop(self, Vector2.ZERO, Vector2(hub, hub) * 1.22, -_clock * base_speed, Color(ring_tint, 0.9))
