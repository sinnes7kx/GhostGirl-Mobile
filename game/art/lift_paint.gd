extends RefCounted
## Visual dimensions shared by runtime and the editor. Collision stays
## at y=0, width 150, regardless of the decorative silhouette.
const PAINTED := preload("res://art/painted_texture_source.gd")
const ORIGINAL := preload("res://art/clockwork_nave/clock_deck.png")
const WIDTH := 150.0
const STONE := "Aztec"
static func deck(biome: String, custom: Texture2D = null) -> Texture2D:
	if custom!=null:
		return custom
	var image := PAINTED.clockwork("elevator_deck_"+("aztec" if biome==STONE else "gothic"))
	return image if image!=null else ORIGINAL

static func bounds(texture: Texture2D, biome: String, custom: bool = false) -> Rect2:
	if texture==null or custom or texture==ORIGINAL:
		return Rect2(-WIDTH*0.5,0,WIDTH,28)
	var h := WIDTH*float(texture.get_height())/maxf(1.0,float(texture.get_width()))
	# Measured main walking edge within each cropped painted PNG.
	var surface_fraction := 6.0/265.0 if biome==STONE else 19.0/283.0
	return Rect2(-WIDTH*0.5,-h*surface_fraction,WIDTH,h)

static func indicator(biome: String, rect: Rect2, custom: bool = false) -> Vector2:
	if custom:
		return Vector2(0,23)
	return Vector2(0,rect.position.y+rect.size.y*(0.78 if biome==STONE else 0.41))

static func glow_color(biome: String) -> Color:
	return Color("8ed3b2") if biome==STONE else Color("c4adf2")

static func installed(biome: String) -> bool:
	return PAINTED.clockwork("elevator_deck_"+("aztec" if biome==STONE else "gothic"))!=null
