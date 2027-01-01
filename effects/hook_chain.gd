extends Node2D
## The chain of an Eternal hook: the links the plain chain has, in a metal and with a light of its own.
## Whoever holds it gives it its points; they are kept in one array, so nothing is made while it moves.
const LINKS := preload("res://art/ui/chain.png")
const SHADER := preload("res://effects/hook_chain.gdshader")
const MAX_LINKS := 64
var width := 10.0
var points := PackedVector2Array()
var count := 0   ## stretches in use
var _look: Dictionary = {}

func _init() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	points.resize(MAX_LINKS + 1)
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	hide()

## The values of a catalogue entry's `chain`, for the 2D and the 3D chain alike.
static func dress(own: ShaderMaterial, look: Dictionary) -> void:
	own.set_shader_parameter("motion", int(look.get("motion", 0)))
	for part: String in ["deep", "metal", "polish", "light"]:
		own.set_shader_parameter(part, Color(str(look[part])))

func set_look(look: Dictionary, tint: Color) -> void:
	self_modulate = tint
	if look == _look:
		return
	_look = look
	if look.is_empty():
		material = null
		hide()
		return
	if material == null:
		material = ShaderMaterial.new()
		(material as ShaderMaterial).shader = SHADER
	dress(material as ShaderMaterial, look)

func lay(stretches: int) -> void:
	count = mini(stretches, MAX_LINKS)
	show()
	queue_redraw()

## Hanging free from `from`, swinging a little.
func hang(from: Vector2, length: float, stretches: int, clock: float) -> void:
	for i in stretches + 1:
		var t := float(i) / stretches
		points[i] = from + Vector2(sin(clock * 1.7 - t * 2.2) * length * 0.07 * t * t, length * t)
	lay(stretches)

func _draw() -> void:
	var picture := LINKS.get_size()
	for k in count:
		var away := points[k + 1] - points[k]
		draw_set_transform(points[k], away.angle())
		draw_texture_rect_region(LINKS, Rect2(0, -width, away.length() + 0.5, width * 2.0), Rect2(k * picture.x, 0, picture.x, picture.y))
