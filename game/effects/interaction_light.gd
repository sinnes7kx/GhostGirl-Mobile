extends RefCounted
## Pure drawing helpers. These do not affect hitboxes, selection or physics.
const GLOW := preload("res://art/effects/moon_glow.tres")
static func halo(item: CanvasItem, at: Vector2, dimensions: Vector2, tint: Color, strength: float) -> void:
	if strength<=0.001:
		return
	item.draw_texture_rect(GLOW,Rect2(at-dimensions*0.5,dimensions),false,Color(tint,clampf(strength,0.0,1.0)))

static func diamond(item: CanvasItem, at: Vector2, radius: float, ink: Color) -> void:
	item.draw_colored_polygon(PackedVector2Array([at+Vector2(0,-radius*1.6),at+Vector2(radius*0.65,0),at+Vector2(0,radius*1.6),at+Vector2(-radius*0.65,0)]),ink)

static func approach(current: float, target: float, delta: float, seconds: float) -> float:
	return move_toward(current,target,maxf(0.0,delta)/maxf(0.001,seconds))
