extends Sprite2D
## One painting whose colours drift. Its owner draws many things at once, so this one needs a node of its own.
const SHADER := preload("res://effects/colour_drift.gdshader")

static func paint(seconds: float) -> ShaderMaterial:
	if seconds <= 0.0:
		return null
	var own := ShaderMaterial.new()
	own.shader = SHADER
	own.set_shader_parameter("drift", seconds)
	return own

func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	hide()

## Like draw_texture_rect(picture, area) after draw_set_transform(at, turn).
func lay(picture: Texture2D, area: Rect2, at: Vector2, turn: float, tint: Color, seconds: float) -> void:
	if material == null or float((material as ShaderMaterial).get_shader_parameter("drift")) != seconds:
		material = paint(seconds)
	texture = picture
	transform = Transform2D(turn, area.size / picture.get_size(), 0.0, at + area.get_center().rotated(turn))
	self_modulate = tint
	show()
