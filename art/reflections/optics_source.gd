@tool
extends RefCounted
const BASE := "res://art/reflections/optics/"
const GLOW := preload("res://art/effects/moon_glow.tres")
static var _soft: Dictionary = {}
## These paintings are shown at about a fifth of their size. Smaller copies keep
## their fine edges as soft as the props around them instead of crisp and jagged;
## whoever draws one calls `soften` on itself first.
static func texture(key: String) -> Texture2D:
	if _soft.has(key):
		return _soft[key] as Texture2D
	var path := BASE+key+".png"
	if not ResourceLoader.exists(path,"Texture2D"):
		return null
	var art := load(path) as Texture2D
	var pixels := art.get_image()
	if pixels!=null and not pixels.is_empty() and (not pixels.is_compressed() or pixels.decompress()==OK) and pixels.generate_mipmaps()==OK:
		art = ImageTexture.create_from_image(pixels)
	_soft[key] = art
	return art
static func soften(item: CanvasItem) -> void:
	item.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
static func load_set() -> Dictionary:
	var result := {}
	for key in ["mirror_frame","mirror_blade","emitter","receiver","cradle","prism"]:
		var art := texture(key)
		if art==null:
			return {}
		result[key] = art
	return result
static func glow(item: CanvasItem,center: Vector2,size: Vector2,alpha: float) -> void:
	item.draw_texture_rect(GLOW,Rect2(center-size*0.5,size),false,Color(0.77,0.57,1.0,alpha))
