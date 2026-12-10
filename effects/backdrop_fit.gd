extends RefCounted
## Fit full paintings uniformly. Uncovered edge bands get a subdued, local
## color extension, not a second stretched copy of the architecture.
const EDGE_SHADER := preload("res://effects/backdrop_edges.gdshader")

static func contained_rect(extent: Vector2, dimensions: Vector2) -> Rect2:
	if extent.x<=0.0 or extent.y<=0.0 or dimensions.x<=0.0 or dimensions.y<=0.0:
		return Rect2()
	var scale_factor := minf(extent.x/dimensions.x,extent.y/dimensions.y)
	var fitted := dimensions*scale_factor
	return Rect2((extent-fitted)*0.5,fitted)

## Fraction of the painting (along its cropped axis) hidden by cover fit.
static func cover_crop(extent: Vector2, dimensions: Vector2) -> float:
	if extent.x<=0.0 or extent.y<=0.0 or dimensions.x<=0.0 or dimensions.y<=0.0:
		return 1.0
	var scale_factor := maxf(extent.x/dimensions.x,extent.y/dimensions.y)
	var shown := extent/(dimensions*scale_factor)
	return 1.0-minf(shown.x,shown.y)

static func attach(painting: TextureRect, preserve_cover: bool = false) -> void:
	if not preserve_cover:
		painting.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	painting.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	painting.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	painting.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not painting.has_node("PaintingEdgeFill"):
		var edges := ColorRect.new()
		edges.name = "PaintingEdgeFill"
		edges.mouse_filter = Control.MOUSE_FILTER_IGNORE
		edges.show_behind_parent = true
		var material := ShaderMaterial.new()
		material.shader = EDGE_SHADER
		edges.material = material
		painting.add_child(edges)
		edges.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		painting.resized.connect(refresh.bind(painting))
	refresh(painting)

static func refresh(painting: TextureRect) -> void:
	var edges := painting.get_node_or_null("PaintingEdgeFill") as ColorRect
	if edges==null:
		return
	if painting.texture==null or painting.size.x<=0.0 or painting.size.y<=0.0 or painting.stretch_mode==TextureRect.STRETCH_KEEP_ASPECT_COVERED:
		edges.hide()
		return
	var dimensions := Vector2(painting.texture.get_size())
	var fit := contained_rect(painting.size,dimensions)
	if fit.size.x<=0.0 or fit.size.y<=0.0 or (painting.size-fit.size).length()<1.0:
		edges.hide()
		return
	var material := edges.material as ShaderMaterial
	material.set_shader_parameter("painting_tex",painting.texture)
	material.set_shader_parameter("fit_origin",fit.position/painting.size)
	material.set_shader_parameter("fit_extent",fit.size/painting.size)
	edges.show()
