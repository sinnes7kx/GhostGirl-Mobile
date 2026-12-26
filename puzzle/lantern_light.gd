class_name LanternLight
extends Node2D
## The reach of a carried light. Child of a keepsake: lace and rings that were laid
## to rest are real only inside this circle, wherever the keepsake goes.
const GLOW := preload("res://art/clockwork_nave/lantern_glow.png")
@export_range(60.0, 600.0, 5.0) var radius := 250.0:
	set(v):
		radius = v
		queue_redraw()
@export var tint := Color(1.0, 0.82, 0.62)
var _clock := 0.0

func _ready() -> void:
	add_to_group("lantern_light")
	z_index = -1

func keepsake() -> Crate:
	return get_parent() as Crate

func burning() -> bool:
	var lamp := keepsake()
	return lamp != null and lamp.modulate.a > 0.5

## In her hands or at rest; a light in full flight kindles nothing.
func steady() -> bool:
	var lamp := keepsake()
	return burning() and not lamp._respawning and (lamp.freeze or lamp.linear_velocity.length() < 60.0)

## The nearest burning lantern of this room that reaches `at`, or null.
static func on(member: Node, at: Vector2) -> LanternLight:
	for light: LanternLight in member.get_tree().get_nodes_in_group("lantern_light"):
		if light.keepsake() == null or light.keepsake().get_parent() != member.get_parent():
			continue
		if light.burning() and light.keepsake().global_position.distance_to(at) <= light.radius:
			return light
	return null

func _process(delta: float) -> void:
	_clock += delta
	queue_redraw()

func _draw() -> void:
	var breath := 1.0 + 0.012 * sin(_clock * 2.1) + 0.006 * sin(_clock * 5.3)
	var r := radius * breath
	draw_texture_rect(GLOW, Rect2(-r * 1.15, -r * 1.15, r * 2.3, r * 2.3), false, Color(tint, 0.16))
	# Where the light ends: a faint, slowly turning ring of dust.
	for i in 72:
		var a := float(i) * TAU / 72.0 + _clock * 0.035
		var size := 5.0 + 3.0 * sin(float(i) * 2.4 + _clock * 1.3)
		var at := Vector2.from_angle(a) * (r + 3.0 * sin(float(i) * 1.7 + _clock))
		draw_texture_rect(GLOW, Rect2(at - Vector2(size, size), Vector2(size, size) * 2.0), false, Color(tint, 0.34))
