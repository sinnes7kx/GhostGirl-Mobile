class_name MoonArc
extends Node2D
## The crescent of moonlight that follows Ghost Girl's arm when she throws or casts.
## Painted here and not into her sheets, so it suits every dress and every hook.
const SHADER := preload("res://effects/moon_arc.gdshader")
const SWEEP := 0.085               ## seconds for the light to run along the arc
const FADE := 0.30                 ## seconds until the last of it is gone
const RADIUS := 62.0
const THICKNESS := 0.46            ## of the radius, at its fullest
const FROM := -1.95                ## where it begins and ends, measured from the way she aims
const TO := 0.95
const PIECES := 40
const MOON := Color("a878ff")
static var _crescent: ArrayMesh
var _age := -1.0

func _init() -> void:
	name = "MoonArc"
	visible = false
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var own := ShaderMaterial.new()
	own.shader = SHADER
	material = own

## `aim` is where the throw goes.
func sweep(center: Vector2, aim: Vector2, tint := MOON, size := 1.0) -> void:
	var side := -1.0 if aim.x < 0.0 else 1.0
	var tilt := clampf(Vector2(aim.x * side, aim.y).angle(), -1.1, 0.5) * 0.7
	# Mirrored for the left; the arc always swings over her head side, never through her.
	transform = Transform2D(Vector2(side, 0), Vector2(0, 1), center) * Transform2D(tilt, Vector2.ZERO).scaled(Vector2.ONE * RADIUS * size)
	var own := material as ShaderMaterial
	own.set_shader_parameter("tint", tint)
	_age = 0.0
	visible = true
	_show()

func active() -> bool:
	return _age >= 0.0

func stop() -> void:
	_age = -1.0
	visible = false

func _process(delta: float) -> void:
	if _age < 0.0:
		return
	_age += delta
	if _age >= SWEEP + FADE:
		stop()
		return
	_show()

func _show() -> void:
	var own := material as ShaderMaterial
	# Most of the arc is there on the very first frame: a throw answers at once.
	own.set_shader_parameter("drawn", lerpf(0.45, .66, ease(clampf(_age / SWEEP, 0.0, 1.0), 0.45)))
	var late := clampf((_age - SWEEP) / FADE, 0.0, 1.0)
	own.set_shader_parameter("gone", late)
	own.set_shader_parameter("light", 1.0 - late * late)

func _draw() -> void:
	draw_mesh(crescent(), null)

static func crescent() -> ArrayMesh:
	if _crescent != null:
		return _crescent
	var points := PackedVector2Array()
	var uvs := PackedVector2Array()
	var order := PackedInt32Array()
	for i in PIECES + 1:
		var u := float(i) / PIECES
		var way := Vector2.from_angle(lerpf(FROM, TO, u))
		var full := pow(sin((PI / 2) * pow(u, 1.25)), 0.8) * THICKNESS if i > 0 and i < PIECES else 0.0
		points.append_array([way * (1.0 - full), way])
		uvs.append_array([Vector2(u, 0), Vector2(u, 1)])
		if i < PIECES:
			var a := i * 2
			order.append_array([a, a + 1, a + 2, a + 1, a + 3, a + 2])
	var parts := []
	parts.resize(Mesh.ARRAY_MAX)
	parts[Mesh.ARRAY_VERTEX] = points
	parts[Mesh.ARRAY_TEX_UV] = uvs
	parts[Mesh.ARRAY_INDEX] = order
	_crescent = ArrayMesh.new()
	_crescent.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, parts)
	return _crescent
