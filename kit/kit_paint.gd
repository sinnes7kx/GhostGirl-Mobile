@tool
extends RefCounted
## Pictures for the kit's own pieces, shared by the game and the editor preview.
const PAINTED := preload("res://art/painted_surfaces.gd")
const GLOW := preload("res://art/effects/moon_glow.tres")
const WARM := preload("res://art/clockwork_nave/lantern_glow.png")
const FLAME := preload("res://art/lantern_bride/flame.png")
const SCONCE := preload("res://art/lantern_bride/sconce.png")
const LACE := preload("res://art/lantern_bride/lace.png")
const RING := preload("res://art/weighed_door/ring.png")
const DOORWAY := preload("res://art/clockwork_nave/clock_doorway.png")
const IRON := preload("res://art/weighed_door/gate_header.png")
const TILE := 64.0

static func flame(item: CanvasItem, foot: Vector2, clock: float, seed_value: float, scale := 1.0) -> void:
	var stir := sin(clock * 7.3 + seed_value * 2.1)
	var extent := Vector2(28.0 - stir, 34.0 + 2.6 * stir) * scale
	item.draw_texture_rect(FLAME, Rect2(foot - Vector2(extent.x * 0.5, extent.y * 0.85), extent), false, Color(1.25, 1.15, 1.05))

## Origin is the hook ring; the wheel of candles hangs above it.
static func chandelier(item: CanvasItem, clock: float, light: float) -> void:
	var rim := Vector2(0, -66)
	var span := Vector2(92, 15)
	var iron := Color("2b2336")
	var brass := Color("b99a72").lerp(Color("ffe3bd"), light * 0.5)
	item.draw_texture_rect(WARM, Rect2(-190, -250, 380, 330), false, Color(1.0, 0.82, 0.62, 0.30 + 0.03 * sin(clock * 5.1)))
	for side: float in [-1.0, -0.4, 0.4, 1.0]:
		var foot := rim + Vector2(span.x * side * 0.97, 0)
		item.draw_line(Vector2(0, -132), foot, iron, 5.0, true)
		item.draw_line(Vector2(0, -132), foot, brass, 1.8, true)
	_candles(item, rim, span, clock, true)
	var wheel := PackedVector2Array()
	for i in 49:
		wheel.append(rim + Vector2.from_angle(float(i) * TAU / 48.0) * span)
	item.draw_polyline(wheel, iron, 11.0, true)
	item.draw_polyline(wheel, brass, 3.0, true)
	_candles(item, rim, span, clock, false)
	item.draw_line(Vector2(0, -132), Vector2(0, -20), iron, 7.0, true)
	item.draw_line(Vector2(0, -132), Vector2(0, -20), brass, 2.4, true)
	item.draw_circle(rim, 9.0, iron)
	item.draw_circle(rim, 5.0, brass)
	item.draw_texture_rect(RING, Rect2(-21, -22, 42, 44), false, Color.WHITE.lerp(Color(1.22, 1.12, 1.25), light))

static func _candles(item: CanvasItem, rim: Vector2, span: Vector2, clock: float, back: bool) -> void:
	for i in 8:
		var axis := Vector2.from_angle((float(i) + 0.5) * TAU / 8.0)
		if (axis.y < 0.0) != back:
			continue
		var foot := rim + axis * span
		item.draw_rect(Rect2(foot + Vector2(-4, -25), Vector2(8, 25)), Color("d8c5cf") if not back else Color("9a8798"))
		flame(item, foot + Vector2(0, -23), clock, float(i), 0.85)

## A column of moonlit air. Origin is the middle of the grate; it rises by size.y.
static func updraft(item: CanvasItem, size: Vector2, clock: float, power: float) -> void:
	var half := size.x * 0.5
	if power > 0.0:
		var foot := Color(0.66, 0.78, 1.0, 0.62 * power)
		var top := Color(0.80, 0.72, 1.0, 0.10 * power)
		item.draw_polygon(PackedVector2Array([Vector2(-half, 0), Vector2(half, 0), Vector2(half, -size.y - 30.0), Vector2(-half, -size.y - 30.0)]), PackedColorArray([foot, foot, top, top]))
		for i in maxi(6, int(size.x * size.y / 5200.0)):
			var lane := fposmod(float(i) * 0.6180339, 1.0)
			var climb := fposmod(clock * (0.16 + 0.05 * float(i % 4)) + float(i) * 0.371, 1.0)
			var fade := sin(climb * PI) * power
			var at := Vector2(lerpf(-half + 9.0, half - 9.0, lane) + sin(clock * 1.3 + float(i)) * 7.0, -climb * size.y)
			item.draw_line(at, at + Vector2(0, 26.0 + 8.0 * float(i % 3)), Color(0.86, 0.90, 1.0, 0.75 * fade), 2.2, true)
			item.draw_texture_rect(GLOW, Rect2(at - Vector2(11, 11), Vector2(22, 22)), false, Color(0.90, 0.92, 1.0, 0.95 * fade))
		item.draw_texture_rect(GLOW, Rect2(-half * 1.2, -26, size.x * 1.2, 48), false, Color(0.70, 0.78, 1.0, 0.6 * power))
	item.draw_texture_rect(IRON, Rect2(-half, -6, size.x, 14), false, Color(1.25, 1.2, 1.4))

static func exit_door(item: CanvasItem, size: Vector2, clock: float) -> void:
	var foot := Vector2(size.x * 0.5, size.y)
	var w := size.x * 0.5 - 14.0
	var h := size.y - 18.0
	PAINTED._textured_arch(item, foot, w + 14.0, h + 18.0, PAINTED.CARVED, Color(0.82, 0.76, 0.88))
	item.draw_texture_rect(DOORWAY, Rect2(foot - Vector2(w, h), Vector2(w * 2.0, h)), false)
	PAINTED._trim(item, foot, w + 5.0, h + 7.0, Color("ad96b4"), 2.0)
	var breath := 0.30 + 0.06 * sin(clock * 1.7)
	item.draw_texture_rect(GLOW, Rect2(foot + Vector2(-w * 1.1, -h * 0.85), Vector2(w * 2.2, h * 0.95)), false, Color(0.95, 0.80, 1.0, breath))

static func moonshaft(item: CanvasItem, size: Vector2, tint: Color) -> void:
	var bright := Color(tint, 0.10)
	var gone := Color(tint, 0.0)
	for inset: float in [0.0, 0.05, 0.10, 0.15, 0.20, 0.25, 0.30, 0.35]:
		var a := size.x * (0.30 + inset * 0.4)
		var b := size.x * (0.70 - inset * 0.4)
		item.draw_polygon(PackedVector2Array([Vector2(a, 0), Vector2(b, 0), Vector2(size.x * (1.0 - inset), size.y), Vector2(size.x * inset, size.y)]), PackedColorArray([bright, bright, gone, gone]))
