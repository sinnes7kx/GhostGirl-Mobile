@tool
extends RefCounted
const BASE := "res://art/reflections/optics/"
const GLOW := preload("res://art/effects/moon_glow.tres")
static func texture(key: String) -> Texture2D:
	var path := BASE+key+".png"
	return load(path) as Texture2D if ResourceLoader.exists(path,"Texture2D") else null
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
