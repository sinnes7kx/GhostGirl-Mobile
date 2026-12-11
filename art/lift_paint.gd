extends RefCounted
## Visual dimensions shared by runtime and the editor. Local y=0 is the walking surface.
const PAINTED := preload("res://art/painted_texture_source.gd")
const ORIGINAL := preload("res://art/clockwork_nave/clock_deck.png")
const WIDTH := 300.0
const STONE := "Aztec"
static func deck(biome: String, custom: Texture2D = null) -> Texture2D:
	if custom!=null:
		return custom
	var image := PAINTED.clockwork("elevator_deck_"+("aztec" if biome==STONE else "gothic"))
	return image if image!=null else ORIGINAL

static func bounds(texture: Texture2D) -> Rect2:
	var height := WIDTH * float(texture.get_height()) / float(texture.get_width())
	return Rect2(-WIDTH * 0.5, 0.0, WIDTH, height)

static func indicator(biome: String, rect: Rect2, custom: bool = false) -> Vector2:
	if custom:
		return Vector2(0,23)
	return Vector2(0,rect.position.y+rect.size.y*(0.78 if biome==STONE else 0.41))

static func glow_color(biome: String) -> Color:
	return Color("8ed3b2") if biome==STONE else Color("c4adf2")

static func installed(biome: String) -> bool:
	return PAINTED.clockwork("elevator_deck_"+("aztec" if biome==STONE else "gothic"))!=null
