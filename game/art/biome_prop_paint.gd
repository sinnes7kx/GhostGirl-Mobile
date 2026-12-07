extends RefCounted
## Painted interactive prop visuals. Collision dimensions remain authoritative.
const SOURCE := preload("res://art/painted_texture_source.gd")
const OLD_GATE := preload("res://art/weighed_door/gate_bars.png")
const OLD_PLATE := preload("res://art/weighed_door/plate.png")
const OLD_WEIGHT := preload("res://art/weighed_door/crate.png")
static func installed(kind: String, biome: String) -> Texture2D:
	var theme := "aztec" if biome=="Aztec" else "gothic"
	return SOURCE.png("res://art/biome_props/"+theme+"_"+kind+".png")

static func art(kind: String, biome: String, custom: Texture2D = null) -> Texture2D:
	if custom!=null:
		return custom
	var image := installed(kind,biome)
	if image!=null:
		return image
	match kind:
		"gate": return OLD_GATE
		"plate": return OLD_PLATE
		_: return OLD_WEIGHT

static func weight_rect(texture: Texture2D, extent: float = 44.0) -> Rect2:
	# The ring is ornamental, above the square body. Anchor its feet to the
	# original collision bottom instead of vertically centering the whole art.
	var h := extent*float(texture.get_height())/maxf(1.0,float(texture.get_width()))
	return Rect2(-extent*0.5,extent*0.5-h,extent,h)

static func plate_rect(texture: Texture2D, width: float, depression: float = 0.0) -> Rect2:
	var h := width*float(texture.get_height())/maxf(1.0,float(texture.get_width()))
	return Rect2(-width*0.5,-h*0.30+depression,width,h)

static func gate_rect(texture: Texture2D, height: float, lift: float = 0.0) -> Rect2:
	var w := height*float(texture.get_width())/maxf(1.0,float(texture.get_height()))
	# Ornament overhang is visual only, like the existing painted gate frame.
	# Keep natural proportions rather than squash the carved reliefs.
	return Rect2(-w*0.5,-height-lift,w,height)

static func tint(biome: String) -> Color:
	return Color("8ed3b2") if biome=="Aztec" else Color("e6c399")

## Adapt already-authored room sprites only when the corresponding PNG exists.
## Existing position, scale and textures remain untouched otherwise.
static func apply_sprite(sprite: Sprite2D, kind: String, biome: String, extent: float) -> void:
	var image := installed(kind,biome)
	if image==null or sprite==null:
		return
	var rect := weight_rect(image,extent) if kind=="weight" else (plate_rect(image,extent) if kind=="plate" else gate_rect(image,extent))
	sprite.texture = image
	sprite.centered = false
	sprite.position = rect.position
	sprite.scale = rect.size/image.get_size()
	if sprite.region_enabled:
		sprite.region_rect = Rect2(Vector2.ZERO,image.get_size())
