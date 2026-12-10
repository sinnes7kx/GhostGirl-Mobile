@tool
extends Node2D
## A slow moon-orrery set into a backdrop wall: concentric rings with small
## moons orbiting at different rates, a glowing moon at the hub. Decorative
## only (no collision, no gameplay). Pairs with the painted hall; place it in
## a plain bay (backdrop_window_pattern "-"). Moon theme, not a gear.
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
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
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
		_ellipse(size, spin, Color(ring_tint, 0.7), 3.5)
		# A moon riding each ring.
		var a := spin * 2.3 + float(i) * 2.1
		var p := Vector2(cos(a) * size.x, sin(a) * size.y).rotated(0.0)
		var moon_r := radius * (0.07 + 0.02 * float(i))
		draw_texture_rect(GLOW, Rect2(p - Vector2(moon_r, moon_r) * 2.0, Vector2(moon_r, moon_r) * 4.0), false, Color(moon_tint, 0.3))
		draw_circle(p, moon_r, Color(moon_tint))
		draw_arc(p, moon_r, 0.0, TAU, 20, Color(ring_tint.lerp(Color.WHITE, 0.4), 0.5), 1.5, true)
	# Hub moon with a crescent shade.
	var hub := radius * 0.16
	draw_circle(Vector2.ZERO, hub, Color(moon_tint))
	draw_circle(Vector2(hub * 0.45, -hub * 0.2), hub * 0.92, Color(ring_tint.darkened(0.35)))
	draw_arc(Vector2.ZERO, hub + 6.0, 0.0, TAU, 40, Color(ring_tint, 0.6), 2.0, true)

func _ellipse(size: Vector2, rot: float, color: Color, width: float) -> void:
	var pts := PackedVector2Array()
	for i in 65:
		var a := float(i) / 64.0 * TAU
		pts.append(Vector2(cos(a) * size.x, sin(a) * size.y).rotated(rot * 0.18))
	draw_polyline(pts, color, width, true)
