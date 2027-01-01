@tool
extends RefCounted
## Pictures for the pieces her spell works on, shared by the game and the editor.
## Amethyst always means the same thing: moonlight does something here.
const CRYSTAL := preload("res://kit/crystal_paint.gd")
const GLOW := preload("res://art/effects/moon_glow.tres")
const WARM := preload("res://art/clockwork_nave/lantern_glow.png")
const CHAIN := preload("res://art/weighed_door/chain.png")
const RAIL := preload("res://art/weighed_door/gate_header.png")
const COG := preload("res://art/clockwork_nave/throwing_cog.png")
const LANTERN := preload("res://art/clockwork_nave/lantern.png")
const DECK := preload("res://art/clockwork_nave/elevator_deck_gothic.png")
const FLAME := preload("res://art/lantern_bride/flame.png")
const LINK := 14.0          ## width of a heavy chain
static var _soft: Dictionary = {}
static var _clusters: Dictionary = {}

## Large paintings shown small need smaller copies, or their edges turn sharp.
static func soft(art: Texture2D) -> Texture2D:
	if art == null:
		return null
	if not _soft.has(art):
		var pixels := art.get_image()
		var made := art
		if pixels != null and not pixels.is_empty() and (not pixels.is_compressed() or pixels.decompress() == OK) and pixels.generate_mipmaps() == OK:
			made = ImageTexture.create_from_image(pixels)
		_soft[art] = made
	return _soft[art] as Texture2D

static func soften(item: CanvasItem) -> void:
	item.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

static func fitted(item: CanvasItem, art: Texture2D, center: Vector2, width: float, tint := Color.WHITE) -> void:
	var image := soft(art)
	if image != null:
		var extent := Vector2(width, width * image.get_height() / image.get_width())
		item.draw_texture_rect(image, Rect2(center - extent * 0.5, extent), false, tint)

static func glow(item: CanvasItem, center: Vector2, extent: Vector2, tint: Color) -> void:
	item.draw_texture_rect(GLOW, Rect2(center - extent * 0.5, extent), false, tint)

static func chain(item: CanvasItem, from: Vector2, length: float, width := LINK, tint := Color(0.92, 0.86, 0.96)) -> void:
	var image := soft(CHAIN)
	var step := width * image.get_height() / image.get_width()
	var y := 0.0
	while y < length:
		var part := minf(step, length - y)
		item.draw_texture_rect_region(image, Rect2(from.x - width * 0.5, from.y + y, width, part), Rect2(0, 0, image.get_width(), image.get_height() * part / step), tint)
		y += part

## Crystals of one size are cut once and kept as meshes: four layers, light and shards,
## behind and in front. `at` is the middle of the root; `turn` 0 hangs down from it.
static func cluster(item: CanvasItem, at: Vector2, extent: Vector2, turn: float, bright: float, grown := 1.0) -> void:
	if grown <= 0.01:
		return
	if not _clusters.has(extent):
		_clusters[extent] = [_light_mesh(extent, false), _shard_mesh(extent, false), _light_mesh(extent, true), _shard_mesh(extent, true)]
	var where := Transform2D(turn, Vector2(grown, grown), 0.0, at)
	var lit := Color(bright, bright * 0.9, bright * 1.05)
	for i in 4:
		item.draw_mesh(_clusters[extent][i], CRYSTAL.ART, where, lit if i % 2 == 0 else Color.WHITE)

static func _light_mesh(extent: Vector2, front: bool) -> ArrayMesh:
	var forms := []
	for form: Array in CRYSTAL.CLUSTER:
		if form[4] == front:
			var points := PackedVector2Array()
			var uvs := PackedVector2Array()
			for p: Vector2 in CRYSTAL.OUTLINE:
				points.append(CRYSTAL._place(p, form, extent, true))
				uvs.append((CRYSTAL.CLEAR.position + (p - CRYSTAL.AREA.position) / CRYSTAL.AREA.size * CRYSTAL.CLEAR.size) / CRYSTAL.ART.get_size())
			forms.append([points, uvs])
	return _mesh(forms)

static func _shard_mesh(extent: Vector2, front: bool) -> ArrayMesh:
	var forms := []
	for shard: Dictionary in CRYSTAL.shards(extent, true):
		if shard.front == front:
			forms.append([Transform2D(0.0, shard.at as Vector2) * (shard.points as PackedVector2Array), shard.uvs])
	return _mesh(forms)

static func _mesh(forms: Array) -> ArrayMesh:
	var points := PackedVector2Array()
	var uvs := PackedVector2Array()
	var order := PackedInt32Array()
	for form: Array in forms:
		for i in Geometry2D.triangulate_polygon(form[0]):
			order.append(points.size() + i)
		points.append_array(form[0])
		uvs.append_array(form[1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = order
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_FLAG_USE_2D_VERTICES)
	return mesh

static func rail(item: CanvasItem, from: float, to: float) -> void:
	var image := soft(RAIL)
	var x := from - 40.0
	while x < to + 40.0:
		var part := minf(170.0, to + 40.0 - x)
		item.draw_texture_rect_region(image, Rect2(x, -4, part, 18), Rect2(0, 0, image.get_width() * part / 170.0, image.get_height()), Color(1.1, 1.05, 1.2))
		x += part

## A chain with an amethyst link in it. Origin is where it hangs from.
static func load_chain(item: CanvasItem, length: float, link: float, whole: bool, bright: float) -> void:
	chain(item, Vector2.ZERO, (length if whole else link - 10.0))
	fitted(item, COG, Vector2(0, 4), 46.0)
	if whole and link > 0.0:
		link_crystal(item, Vector2(0, link), bright)

static func link_crystal(item: CanvasItem, at: Vector2, bright: float) -> void:
	glow(item, at, Vector2(110, 110), Color(0.80, 0.58, 1.0, 0.22 * bright))
	cluster(item, at + Vector2(0, 2), Vector2(34, 24), 0.0, bright)
	cluster(item, at - Vector2(0, 2), Vector2(34, 24), PI, bright)

static func deck(item: CanvasItem, width: float, tint: Color) -> void:
	var image := soft(DECK)
	item.draw_texture_rect(image, Rect2(-width * 0.5, 0, width, width * image.get_height() / image.get_width()), false, tint)

## A ledge of crystal out of a wall. Origin is its upper edge at the wall.
static func foothold(item: CanvasItem, way: float, length: float, grown: float, bright: float) -> void:
	var count := maxi(2, roundi(length / 44.0))
	var step := length / count
	for i in range(count - 1, -1, -1):
		var part := clampf(grown * (count + 1.0) - i, 0.0, 1.0)
		var tall := lerpf(66.0, 34.0, float(i) / count) * (1.0 if i % 2 == 0 else 0.82)
		cluster(item, Vector2(way * step * (i + 0.5), 0), Vector2(step * 1.55, tall).round(), 0.0, bright, part)
	if grown > 0.0:
		var reach := length * grown
		item.draw_texture_rect(GLOW, Rect2(minf(0.0, way * reach) - 8.0, -7, reach + 16.0, 14), false, Color(0.95, 0.85, 1.0, 0.55 * grown))

static func seed(item: CanvasItem, way: float, bright: float) -> void:
	glow(item, Vector2(way * 12.0, 16), Vector2(120, 120), Color(0.80, 0.58, 1.0, 0.20 * bright))
	cluster(item, Vector2(0, 16), Vector2(46, 40), -PI * 0.5 * way, bright)

## Origin is the middle of the lantern; its emblem hangs below.
static func lantern(item: CanvasItem, length: float, emblem: Texture2D, light: float, flicker: float) -> void:
	chain(item, Vector2(0, -length), length - 34.0, 9.0)
	if light > 0.0:
		var halo := Vector2(330, 310) * (0.95 + 0.05 * flicker)
		item.draw_texture_rect(WARM, Rect2(-halo * 0.5, halo), false, Color(1.0, 0.84, 0.66, 0.62 * light))
	else:
		glow(item, Vector2.ZERO, Vector2(120, 130), Color(0.62, 0.66, 1.0, 0.16))
	fitted(item, LANTERN, Vector2.ZERO, 44.0, Color(0.42, 0.42, 0.62).lerp(Color(1.12, 1.05, 1.0) * (0.95 + 0.05 * flicker), light))
	if emblem != null:
		chain(item, Vector2(0, 36), 12.0, 6.0)
		fitted(item, emblem, Vector2(0, 66), 40.0, Color(0.80, 0.78, 0.94).lerp(Color(1.2, 1.1, 1.0), light))
