extends Sprite2D
## One painting with moving light on it. Its owner draws many things at once, so this one needs a node of its own.
const SHADER := preload("res://effects/colour_drift.gdshader")

static func paint(seconds: float) -> ShaderMaterial:
	if seconds <= 0.0:
		return null
	var own := ShaderMaterial.new()
	own.shader = SHADER
	own.set_shader_parameter("drift", seconds)
	return own

## The same for everything Cosmetics.shine() can describe; null for a piece without moving light.
static func lit(shine: Dictionary) -> ShaderMaterial:
	if shine.is_empty():
		return null
	var own := ShaderMaterial.new()
	own.shader = SHADER
	apply(own, shine)
	return own

static func apply(own: ShaderMaterial, shine: Dictionary) -> void:
	own.set_shader_parameter("drift", shine.get("drift", 0.0))
	own.set_shader_parameter("living", shine.get("living", 0))
	own.set_shader_parameter("liveliness", shine.get("liveliness", 0.0))
	own.set_shader_parameter("living_light", shine.get("living_light", Color.WHITE))

var _shine: Dictionary = {}

func _init() -> void:
	# It is placed anew for every drawing, like the lines and links drawn around it.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	hide()

## Like draw_texture_rect(picture, area) after draw_set_transform(at, turn); `part` is the piece of it to show, in pixels.
func lay(picture: Texture2D, area: Rect2, at: Vector2, turn: float, tint: Color, shine: Dictionary, part: Rect2 = Rect2()) -> void:
	if material == null or not is_same(_shine, shine):
		_shine = shine
		material = lit(shine)
		if material != null and part.has_area():
			(material as ShaderMaterial).set_shader_parameter("views", picture.get_size() / part.size)
	texture = picture
	region_enabled = part.has_area()
	if region_enabled:
		region_rect = part
	transform = Transform2D(turn, area.size / (part.size if region_enabled else picture.get_size()), 0.0, at + area.get_center().rotated(turn))
	self_modulate = tint
	show()
