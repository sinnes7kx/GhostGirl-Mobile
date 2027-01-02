extends RefCounted
## Shared painted raster surfaces for level geometry, pits and the fallback
## hall behind rooms without their own painting. Uses only approved, tracked
## raster materials (masonry, carved stone, night glass, gallery ledge,
## spikes, lantern). No vector stand-ins: callers must enable texture repeat
## on the CanvasItem they draw into (see `prepare`).
const MASONRY := preload("res://art/reflections/masonry.png")
const CARVED := preload("res://art/reflections/carved_stone.png")
const NIGHT_GLASS := preload("res://art/reflections/night_glass.png")
const GALLERY := preload("res://art/clockwork_nave/moon_gallery.png")
const QUATREFOIL := preload("res://art/clockwork_nave/sacristy_stone.png")
const SPIKES := preload("res://art/weighed_door/spikes.png")
const LANTERN := preload("res://art/clockwork_nave/lantern.png")
const LANTERN_GLOW := preload("res://art/clockwork_nave/lantern_glow.png")

## Width of one gallery-ledge module and the height its cap occupies.
const LEDGE_MODULE := 115.0
const LEDGE_CAP := 95.0

static func prepare(item: CanvasItem) -> void:
	item.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	item.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR


## Checker-topped gothic gallery ledge over a tiled body material. Thin
## platforms crop the cap instead of squashing the carved fascia.
static func ledge(item: CanvasItem, rect: Rect2, body: Texture2D = MASONRY, body_tint := Color(0.63,0.56,0.73), cap_tint := Color(0.9,0.86,0.97)) -> void:
	if rect.size.x <= 0.0 or rect.size.y <= 0.0:
		return
	item.draw_texture_rect(body, rect, true, body_tint)
	var cap := minf(rect.size.y, LEDGE_CAP)
	var source_height := float(GALLERY.get_height()) * cap / LEDGE_CAP
	var x := 0.0
	while x < rect.size.x - 0.5:
		var w := minf(LEDGE_MODULE, rect.size.x - x)
		item.draw_texture_rect_region(GALLERY, Rect2(rect.position + Vector2(x, 0.0), Vector2(w, cap)), Rect2(0, 0, GALLERY.get_width() * w / LEDGE_MODULE, source_height), cap_tint)
		x += LEDGE_MODULE
	if rect.size.y > cap + 2.0:
		# Soft occlusion where the cap overhangs the body.
		var depth := minf(14.0, rect.size.y - cap)
		for i in 4:
			var f := float(i) / 4.0
			item.draw_rect(Rect2(rect.position + Vector2(0.0, cap + depth * f), Vector2(rect.size.x, depth / 4.0 + 0.5)), Color(0.04, 0.02, 0.07, 0.32 * (1.0 - f)))
	item.draw_line(rect.position, rect.position + Vector2(rect.size.x, 0.0), Color("cbbdd0"), 2.0, true)


## Plain structural wall: darker masonry with a carved edge on each side.
static func wall(item: CanvasItem, rect: Rect2) -> void:
	if rect.size.x <= 0.0 or rect.size.y <= 0.0:
		return
	item.draw_texture_rect(MASONRY, rect, true, Color(0.40, 0.36, 0.48))
	var edge := minf(12.0, rect.size.x * 0.5)
	item.draw_texture_rect(CARVED, Rect2(rect.position, Vector2(edge, rect.size.y)), true, Color(0.55, 0.5, 0.62))
	item.draw_texture_rect(CARVED, Rect2(rect.position + Vector2(rect.size.x - edge, 0.0), Vector2(edge, rect.size.y)), true, Color(0.30, 0.27, 0.36))


## Any picture over a rectangle: repeated every `tile` world pixels across, or stretched once if that is 0.
static func picture(item: CanvasItem, rect: Rect2, texture: Texture2D, tile: float, tint: Color) -> void:
	if tile <= 0.0:
		item.draw_texture_rect(texture, rect, false, tint)
		return
	var shrink := Vector2.ONE * tile / float(texture.get_width())
	item.draw_set_transform(rect.position, 0.0, shrink)
	item.draw_texture_rect(texture, Rect2(Vector2.ZERO, rect.size / shrink), true, tint)
	item.draw_set_transform(Vector2.ZERO)


## One material all over, `tile` world pixels wide however large the block is, with a lit top edge to
## stand on and a dark rim, so that it reads as solid in front of any backdrop.
static func slab(item: CanvasItem, size: Vector2, material: Texture2D, tile: float, tint: Color) -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	var shrink := Vector2(tile, tile) / material.get_size()
	item.draw_set_transform(Vector2.ZERO, 0.0, shrink)
	item.draw_texture_rect(material, Rect2(Vector2.ZERO, size / shrink), true, tint)
	item.draw_set_transform(Vector2.ZERO)
	var lip := minf(7.0, size.y * 0.3)
	item.draw_rect(Rect2(Vector2(0.0, size.y - lip), Vector2(size.x, lip)), Color(0.05, 0.03, 0.09, 0.45))
	item.draw_rect(Rect2(Vector2.ONE, size - Vector2(2.0, 2.0)), Color(0.07, 0.05, 0.11, 0.9), false, 2.0)
	item.draw_rect(Rect2(Vector2.ZERO, Vector2(size.x, lip)), Color(0.72, 0.66, 0.84, 0.35))
	item.draw_line(Vector2(0.0, 1.0), Vector2(size.x, 1.0), Color("cbbdd0"), 2.0, true)


## A dark shaft fading into the deep, with painted iron spikes at the bottom.
static func pit(item: CanvasItem, rect: Rect2) -> void:
	item.draw_rect(rect, Color("07050a"))
	var bands := 10
	for i in bands:
		var f := float(i) / float(bands)
		item.draw_rect(Rect2(rect.position + Vector2(0.0, rect.size.y * f * 0.5), Vector2(rect.size.x, rect.size.y * 0.05 + 1.0)), Color(0.20, 0.15, 0.27, 0.22 * (1.0 - f)))
	# Side walls of the shaft catch a little light.
	for side: float in [0.0, 1.0]:
		var x := rect.position.x + (rect.size.x - 10.0) * side
		item.draw_texture_rect(MASONRY, Rect2(Vector2(x, rect.position.y), Vector2(10.0, rect.size.y)), true, Color(0.30, 0.26, 0.36, 0.85))
	var spike_size := Vector2(72.0, 48.0)
	var count := maxi(1, int(round(rect.size.x / spike_size.x)))
	var w := rect.size.x / float(count)
	for i in count:
		item.draw_texture_rect(SPIKES, Rect2(Vector2(rect.position.x + w * float(i), rect.end.y - spike_size.y), Vector2(w, spike_size.y)), false, Color(0.62, 0.56, 0.68))


static func _arch(c: Vector2, w: float, h: float) -> PackedVector2Array:
	var points := PackedVector2Array([c + Vector2(-w, 0), c + Vector2(-w, -h * 0.56)])
	for i in range(1, 13):
		var t := float(i) / 12.0
		points.append(c + Vector2(-w * (1.0 - t * t), -h * (0.56 + 0.44 * t)))
	for i in range(1, 13):
		var t := 1.0 - float(i) / 12.0
		points.append(c + Vector2(w * (1.0 - t * t), -h * (0.56 + 0.44 * t)))
	points.append(c + Vector2(w, 0))
	return points


static func _textured_arch(item: CanvasItem, c: Vector2, w: float, h: float, tex: Texture2D, tint: Color) -> void:
	var points := _arch(c, w, h)
	var uv := PackedVector2Array()
	for p in points:
		uv.append(Vector2((p.x - c.x + w) / (2.0 * w), (p.y - c.y + h) / h))
	item.draw_polygon(points, PackedColorArray([tint]), uv, tex)


static func _trim(item: CanvasItem, c: Vector2, w: float, h: float, ink: Color, line_width: float) -> void:
	var points := _arch(c, w, h)
	points.append(points[0])
	item.draw_polyline(points, ink, line_width, true)


static func _window(item: CanvasItem, c: Vector2, w: float, h: float, glass: Color) -> void:
	_textured_arch(item, c, w + 22.0, h + 27.0, CARVED, Color(0.45, 0.41, 0.54))
	_textured_arch(item, c, w + 13.0, h + 16.0, CARVED, Color(0.82, 0.76, 0.88))
	_textured_arch(item, c, w, h, NIGHT_GLASS, glass)
	_trim(item, c, w + 16.0, h + 19.0, Color("3b3049"), 5.0)
	_trim(item, c, w + 7.0, h + 8.0, Color("ad96b4"), 2.0)
	var mullion := Color("393043")
	item.draw_line(c, c + Vector2(0, -h * 0.88), mullion, 6.0, true)
	for frac in [0.30, 0.58]:
		item.draw_line(c + Vector2(-w, -h * frac), c + Vector2(w, -h * frac), mullion, 4.0, true)
	item.draw_texture_rect(CARVED, Rect2(c + Vector2(-w - 24.0, 0.0), Vector2(w * 2.0 + 48.0, 16.0)), false, Color(0.78, 0.72, 0.86))


static func _column(item: CanvasItem, x: float, top: float, bottom: float) -> void:
	item.draw_texture_rect(CARVED, Rect2(x - 26.0, top, 52.0, bottom - top), true, Color(0.70, 0.66, 0.80))
	item.draw_line(Vector2(x - 27.0, top), Vector2(x - 27.0, bottom), Color("211b2c"), 4.0, true)
	item.draw_line(Vector2(x + 25.0, top), Vector2(x + 25.0, bottom), Color("211b2c"), 5.0, true)
	for y in [bottom - 22.0]:
		item.draw_texture_rect(CARVED, Rect2(x - 38.0, y, 76.0, 22.0), false, Color(0.9, 0.85, 0.95))
		item.draw_line(Vector2(x - 38.0, y), Vector2(x + 38.0, y), Color("97859f"), 2.0, true)


## Fallback painted hall: tiled masonry wall with arched night-glass windows,
## carved columns and lanterns. One window row stands on each floor level
## (ascending y, world space), sized to the storey above it.
## `window_pattern` repeats per bay: "W" draws a window, "-" leaves plain
## masonry (room for machinery set-pieces). Empty means every bay.
static func hall(item: CanvasItem, bounds: Rect2, floor_levels: PackedFloat32Array, wall_tint := Color(0.58, 0.53, 0.68), glass_tint := Color(0.80, 0.80, 0.98), window_pattern := "") -> void:
	var area := bounds.grow(400.0)
	item.draw_texture_rect(MASONRY, area, true, wall_tint)
	var lowest := floor_levels[floor_levels.size() - 1] if not floor_levels.is_empty() else bounds.end.y
	# Moonlit haze toward the top keeps the wall from reading as a flat tile.
	for i in 12:
		var f := float(i) / 12.0
		item.draw_rect(Rect2(area.position.x, area.position.y + (lowest - area.position.y) * f, area.size.x, (lowest - area.position.y) / 12.0 + 1.0), Color(0.10, 0.07, 0.16, 0.42 * (1.0 - f)))
	var ceiling := bounds.position.y
	var row := 0
	for floor_y in floor_levels:
		var storey := floor_y - ceiling
		if storey >= 300.0:
			_window_row(item, bounds, area, floor_y, clampf(storey - 150.0, 180.0, 560.0), glass_tint, row, window_pattern)
			row += 1
		ceiling = floor_y


static func _window_row(item: CanvasItem, bounds: Rect2, area: Rect2, floor_y: float, window_h: float, glass_tint: Color, row: int, window_pattern := "") -> void:
	var span := 520.0
	var count := maxi(1, int(ceil(bounds.size.x / span)))
	span = bounds.size.x / float(count)
	var w := minf(span * 0.27, 150.0)
	var top := floor_y - window_h - 120.0
	for j in count:
		var x := bounds.position.x + (float(j) + 0.5) * span
		var tint := [glass_tint, glass_tint.lerp(Color(0.95, 0.76, 0.87), 0.35), glass_tint.lerp(Color(0.74, 0.83, 0.98), 0.4)][(j + row) % 3] as Color
		if window_pattern.is_empty() or window_pattern[j % window_pattern.length()] != "-":
			_window(item, Vector2(x, floor_y - 70.0), w, window_h - 12.0 * float((j + row) % 3), tint)
		_column(item, bounds.position.x + float(j) * span, top, floor_y)
		if (j + row) % 2 == 0:
			var lantern_pos := Vector2(bounds.position.x + float(j) * span + 58.0, floor_y - 210.0)
			item.draw_texture_rect(LANTERN_GLOW, Rect2(lantern_pos - Vector2(90, 80), Vector2(180, 160)), false, Color(1.0, 0.83, 0.7, 0.38))
			item.draw_texture_rect(LANTERN, Rect2(lantern_pos - Vector2(17, 31), Vector2(34, 62)), false)
	_column(item, bounds.end.x, top, floor_y)
	item.draw_texture_rect(CARVED, Rect2(area.position.x, top - 20.0, area.size.x, 18.0), true, Color(0.56, 0.5, 0.66))
