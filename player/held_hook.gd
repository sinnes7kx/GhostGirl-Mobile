extends Node2D
## The equipped hook, resting in Ghost Girl's hand. Lives under her sprite and uses the
## sheets' grip point; her fingers (and her body, when the hand is behind it) cover it.
const Atlases = preload("res://player/animation_atlases.gd")
const HANDLE := preload("res://player/held_hook.gdshader")
@export_range(10.0, 80.0, 1.0) var size := 33.0   ## width in world pixels
var allowed := true
var _head: Texture2D
var _tint := Color.WHITE
var _grip := Vector2(0.13, 0.62)
var _angle := 0.0
var _used := Rect2(0, 0, 1, 1)
var _sprite: AnimatedSprite2D

func _ready() -> void:
	_sprite = get_parent() as AnimatedSprite2D
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var own := ShaderMaterial.new()
	own.shader = HANDLE
	material = own
	_sprite.frame_changed.connect(queue_redraw)
	_sprite.animation_changed.connect(queue_redraw)

## `look` is Cosmetics.hook_appearance() (or an empty dictionary for none).
func set_hook(look: Dictionary) -> void:
	_head = look.get("head") as Texture2D
	_tint = look.get("head_tint", Color.WHITE)
	_grip = look.get("grip", Vector2(0.13, 0.62))
	_angle = look.get("grip_angle", 0.21)
	(material as ShaderMaterial).set_shader_parameter("drift", look.get("drift", 0.0))
	if _head != null:
		# The handle is measured on the painted part, whatever margin the file has.
		var pixels := _head.get_image()
		if pixels != null and (not pixels.is_compressed() or pixels.decompress() == OK):
			_used = Rect2(pixels.get_used_rect())
			_used = Rect2(_used.position / _head.get_size(), _used.size / _head.get_size())
	queue_redraw()

func set_allowed(value: bool) -> void:
	if value != allowed:
		allowed = value
		queue_redraw()

## Her fist closes around it before it appears and opens after it is gone.
func strength() -> float:
	if not allowed or _head == null or _sprite == null:
		return 0.0
	return smoothstep(0.35, 0.7, float(Atlases.values(_sprite, "grip")[3]))

## While she runs or jumps her fist tips far back; the hook follows only part of the way,
## so it stays in front of her instead of crossing her face.
static func lean(base: String, angle: float) -> float:
	if base in ["hook_swing", "hook_release"] or angle >= -0.4:
		return angle
	return -0.4 + (angle + 0.4) * 0.15

func _draw() -> void:
	var shown := strength()
	if shown <= 0.0:
		return
	var base := Atlases.base_of(_sprite.animation)
	var sheet: String = Atlases.Sheets.CLIPS[base].sheet
	var own := material as ShaderMaterial
	own.set_shader_parameter("nearer", Atlases.texture(sheet, "front", _sprite.get_meta("girl_outfit", "")))
	own.set_shader_parameter("cell", Atlases.region(base, _sprite.frame).position + Atlases.ORIGIN)
	own.set_shader_parameter("sheet", Atlases.CELL * Atlases.COLUMNS)
	own.set_shader_parameter("mirror", -1.0 if _sprite.flip_h else 1.0)
	var v := Atlases.values(_sprite, "grip")
	var hand := Vector2(v[0], v[1]) / Atlases.ART_SCALE
	var pixels := _used.size * _head.get_size()
	var extent := pixels * (size / Atlases.ART_SCALE / pixels.x)
	var turn := Transform2D(lean(base, float(v[2])) + _angle, hand)
	var side := Vector2(-1.0 if _sprite.flip_h else 1.0, 1.0)
	var points := PackedVector2Array()
	var uvs := PackedVector2Array()
	for corner: Vector2 in [Vector2.ZERO, Vector2(1, 0), Vector2.ONE, Vector2(0, 1)]:
		points.append((turn * ((corner - _grip) * extent)) * side)
		uvs.append(_used.position + corner * _used.size)
	draw_colored_polygon(points, Color(_tint, shown), uvs, _head)
