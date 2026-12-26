extends Node2D
## A soft ribbon behind something thrown or pulled: wider and brighter the faster it goes.
const SAMPLES := 14
const SLOW := 240.0
const FAST := 760.0
var tint := Color("d9c6ff")
var width := 17.0
var _points: PackedVector2Array = []
var _light: PackedFloat32Array = []

func _init() -> void:
	top_level = true
	z_index = -1
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = add

## Once per physics tick, with where the thing is and how fast it moves.
func follow(at: Vector2, speed: float) -> void:
	if not _points.is_empty() and _points[-1].distance_to(at) > 120.0:
		clear()                       # it was put somewhere else; that is no movement
	_points.append(at)
	_light.append(smoothstep(SLOW, FAST, speed))
	if _points.size() > SAMPLES:
		_points.remove_at(0)
		_light.remove_at(0)
	queue_redraw()

func clear() -> void:
	_points.clear()
	_light.clear()
	queue_redraw()

func idle() -> bool:
	for light in _light:
		if light > 0.0:
			return false
	return true

func _draw() -> void:
	var n := _points.size()
	for i in n - 1:
		var a := _points[i]
		var b := _points[i + 1]
		if a.distance_squared_to(b) < 0.25:
			continue
		var ua := float(i) / float(n - 1)
		var ub := float(i + 1) / float(n - 1)
		var side := (b - a).orthogonal().normalized()
		for s in [-1.0, 1.0]:
			draw_polygon(PackedVector2Array([a, a + side * s * width * ua, b + side * s * width * ub, b]), PackedColorArray([Color(tint, 0.30 * ua * _light[i]), Color(tint, 0), Color(tint, 0), Color(tint, 0.30 * ub * _light[i + 1])]))
