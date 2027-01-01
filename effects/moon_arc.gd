class_name MoonArc
extends Node2D
## The streak of moonlight behind Ghost Girl's hand when she throws or casts. It runs along the very path
## her hand takes in that animation (the `grip` points of her sheets), as far as the hand has come.
## Painted here and not into her sheets, so it suits every dress and every hook.
const SHADER := preload("res://effects/moon_arc.gdshader")
const Atlases := preload("res://player/animation_atlases.gd")
const FADE := 0.18                 ## seconds until the last of it is gone
const THICKNESS := 8.0             ## world pixels, at its fullest
const SHOULDER := Vector2(4.0, -62.0)
const PIECES := 40
const MOON := Color("a878ff")
## The part of each animation in which her hand swings: where the streak begins and ends, in clip seconds.
const SWINGS := {"hook_use": Vector2(0.13, 0.33), "hook_air": Vector2(0.12, 0.28), "spell_cast": Vector2(0.03, 0.18), "object_throw": Vector2(0.12, 0.28)}
static var _streaks: Dictionary = {}
var sprite: AnimatedSprite2D      ## she herself: the streak keeps to the picture of her now on screen
var _clip := ""
var _time := 0.0
var _age := -1.0                   ## since her hand came to rest

func _init() -> void:
	name = "MoonArc"
	visible = false
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var own := ShaderMaterial.new()
	own.shader = SHADER
	material = own

## Her hand is at `seconds` of `clip` now. Called again while she winds up; from the release on it runs by itself.
func follow(clip: String, seconds: float, direction: int, tint := MOON) -> void:
	if not SWINGS.has(clip):
		return
	_clip = clip
	_time = seconds
	_age = 0.0 if seconds >= SWINGS[clip].y else -1.0
	# The sheets look to the right; for the left everything is mirrored around her feet.
	transform = Transform2D(Vector2(-1.0 if direction < 0 else 1.0, 0), Vector2(0, 1), Vector2.ZERO)
	(material as ShaderMaterial).set_shader_parameter("tint", tint)
	visible = true
	_show()
	queue_redraw()

func active() -> bool:
	return _clip != ""

func stop() -> void:
	_clip = ""
	visible = false

func _process(delta: float) -> void:
	if _clip == "":
		return
	if _on_screen():
		_read()
	elif _time >= SWINGS[_clip].x:
		_time = SWINGS[_clip].y   # she does something else already
	else:
		_time += delta
	if _time >= SWINGS[_clip].y:
		_age = maxf(0.0, _age) + delta
	if _age >= FADE:
		stop()
		return
	_show()

func _ready() -> void:
	if sprite != null:
		sprite.frame_changed.connect(func() -> void:
			if _on_screen():
				_read()
				_show())

func _on_screen() -> bool:
	return _clip != "" and sprite != null and Atlases.base_of(sprite.animation) == _clip

func _read() -> void:
	var clip: Dictionary = Atlases.Sheets.CLIPS[_clip]
	_time = clip.time[mini(sprite.frame, int(clip.count) - 1)]

func _show() -> void:
	var own := material as ShaderMaterial
	var swing: Vector2 = SWINGS[_clip]
	own.set_shader_parameter("drawn", clampf(inverse_lerp(swing.x, swing.y, _time), 0.0, 1.0) * 1.06)
	var late := clampf(_age / FADE, 0.0, 1.0)
	own.set_shader_parameter("gone", late)
	own.set_shader_parameter("light", 0.7 * (1.0 - late * late))

func _draw() -> void:
	if _clip != "":
		draw_mesh(streak(_clip, Atlases.figure_of(sprite) if sprite != null else ""), null)

## Where her hand is at each of PIECES + 1 even moments of the swing, without the small tremble of single cells.
static func path(clip: String, figure: String = "") -> PackedVector2Array:
	var swing: Vector2 = SWINGS[clip]
	var points := PackedVector2Array()
	for i in PIECES + 1:
		points.append(Atlases.offset_at(clip, "grip", lerpf(swing.x, swing.y, float(i) / PIECES), 1, figure))
	for again in 10:
		var before := points.duplicate()
		for i in range(1, PIECES):
			points[i] = (before[i - 1] + before[i] * 2.0 + before[i + 1]) * 0.25
	return points

static func streak(clip: String, figure: String = "") -> ArrayMesh:
	var key := clip + ":" + figure
	if _streaks.has(key):
		return _streaks[key]
	var hand := path(clip, figure)
	var points := PackedVector2Array()
	var uvs := PackedVector2Array()
	var order := PackedInt32Array()
	for i in PIECES + 1:
		var u := float(i) / PIECES
		# Thin where the swing began, fullest just behind her hand, and closed at the hand itself.
		var full := THICKNESS * pow(u, 0.9) * sqrt(clampf((1.0 - u) / 0.12, 0.0, 1.0))
		var out := (hand[i] - SHOULDER).normalized()
		points.append_array([hand[i] - out * full * 0.75, hand[i] + out * full * 0.25])
		uvs.append_array([Vector2(u, 0), Vector2(u, 1)])
		if i < PIECES:
			var a := i * 2
			order.append_array([a, a + 1, a + 2, a + 1, a + 3, a + 2])
	var parts := []
	parts.resize(Mesh.ARRAY_MAX)
	parts[Mesh.ARRAY_VERTEX] = points
	parts[Mesh.ARRAY_TEX_UV] = uvs
	parts[Mesh.ARRAY_INDEX] = order
	var made := ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, parts)
	_streaks[key] = made
	return made
