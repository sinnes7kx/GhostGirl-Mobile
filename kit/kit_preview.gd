@tool
extends Node2D
## Shows a kit piece in the editor, where its own script does not run. Hidden in play.
const PAINT := preload("res://kit/kit_paint.gd")
const PAINTED := preload("res://art/painted_surfaces.gd")
const ROUTE := preload("res://kit/kit_route.gd")
const CRYSTAL := preload("res://kit/crystal_paint.gd")
const LIFT_PAINT := preload("res://art/lift_paint.gd")
const OPTICS := preload("res://art/reflections/optics_source.gd")
const DECK := preload("res://art/clockwork_nave/clock_deck.png")
const CHAIN := preload("res://art/weighed_door/chain.png")
const KEYS := ["size", "tiles", "length", "chain_length", "rise_tiles", "facing", "hanging", "contents", "powered", "on", "always_open", "solid_when_powered", "tint", "lane_tiles", "inputs", "outputs"]
const NORMALS := [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]
const INK := Color("ceb4ec")
@export var kind := ""
var _last := ""

func _ready() -> void:
	if not Engine.is_editor_hint():
		hide()
		set_process(false)
		return
	PAINTED.prepare(self)
	z_index = -1 if kind == "chamber" else 0

func _value(key: String, fallback: Variant) -> Variant:
	var value: Variant = get_parent().get(key) if get_parent() != null else null
	return fallback if value == null else value

func _routes() -> Array[PackedVector2Array]:
	return ROUTE.all(get_parent() as Node2D, _value("inputs", []), _value("outputs", []), float(_value("lane_tiles", 1.0)) * 64.0)

func _process(_delta: float) -> void:
	var now := ""
	for key: String in KEYS:
		now += str(get_parent().get(key)) + "|"
	if kind == "wire":
		now += str(_routes())
	if now != _last:
		_last = now
		_fit_shape()
		queue_redraw()

func _fit_shape() -> void:
	var collider := get_parent().get_node_or_null("CollisionShape2D") as CollisionShape2D
	if collider == null or kind not in ["updraft", "pit", "exit", "crystal"]:
		return
	var size: Vector2 = _value("size", Vector2(128, 128))
	var rect := RectangleShape2D.new()
	rect.size = size
	collider.shape = rect
	if kind == "crystal":
		rect.size.x *= 0.84
		collider.position = Vector2(0, size.y * (0.5 if bool(_value("hanging", false)) else -0.5))
		return
	collider.position = Vector2(0, -size.y * 0.5) if kind == "updraft" else size * 0.5

func _label(at: Vector2, text: String) -> void:
	draw_string(ThemeDB.fallback_font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("f0d7fa"))

func _box(rect: Rect2, ink := INK) -> void:
	draw_rect(rect, Color(ink, 0.10))
	draw_rect(rect, Color(ink, 0.8), false, 1.5)

func _arrow(axis: Vector2, from: float, to: float) -> void:
	draw_line(axis * from, axis * to, INK, 2.0, true)
	draw_colored_polygon(PackedVector2Array([axis * (to + 12.0), axis * to + axis.orthogonal() * 7.0, axis * to - axis.orthogonal() * 7.0]), INK)

func _draw() -> void:
	if not Engine.is_editor_hint() or get_parent() == null:
		return
	var axis: Vector2 = NORMALS[clampi(int(_value("facing", 0)), 0, 3)]
	var size: Vector2 = _value("size", Vector2(128, 128))
	match kind:
		"chamber":
			var tiles: Vector2i = _value("tiles", Vector2i(20, 12))
			var extent := Vector2(tiles) * 64.0
			for x in tiles.x + 1:
				draw_line(Vector2(x * 64, 0), Vector2(x * 64, extent.y), Color(INK, 0.22 if x % 5 else 0.45), 1.0)
			for y in tiles.y + 1:
				draw_line(Vector2(0, y * 64), Vector2(extent.x, y * 64), Color(INK, 0.22 if y % 5 else 0.45), 1.0)
			draw_rect(Rect2(Vector2.ZERO, extent), Color("ffd08c"), false, 4.0)
		"wire":
			for line in _routes():
				draw_polyline(line, Color("2a2135"), 8.0, true)
				draw_polyline(line, Color("ffcf8a"), 2.4, true)
		"updraft":
			PAINT.updraft(self, size, 1.0, 1.0 if bool(_value("powered", true)) else 0.0)
			_box(Rect2(-size.x * 0.5, -size.y, size.x, size.y))
		"pit":
			PAINTED.pit(self, Rect2(Vector2.ZERO, size))
		"exit":
			PAINT.exit_door(self, size, 0.0)
			_label(Vector2(4, -6), "EXIT")
		"chandelier":
			var length: float = _value("chain_length", 260.0)
			var links := Vector2(CHAIN.get_width(), (length - 120.0) * CHAIN.get_width() / 10.0)
			draw_texture_rect_region(CHAIN, Rect2(-5, -length, 10, length - 120.0), Rect2(Vector2.ZERO, links))
			PAINT.chandelier(self, 0.0, 0.0)
		"elevator":
			var rise := float(_value("rise_tiles", 4)) * 64.0
			var deck: Texture2D = LIFT_PAINT.deck("Gothic", null)
			draw_texture_rect(deck, LIFT_PAINT.bounds(deck), false)
			draw_line(Vector2.ZERO, Vector2(0, -rise), INK, 2.0, true)
			_box(Rect2(-LIFT_PAINT.WIDTH * 0.5, -rise, LIFT_PAINT.WIDTH, 18))
		"crystal":
			var hangs := bool(_value("hanging", false))
			CRYSTAL.preview(self, size, hangs)
			if _value("contents", null) != null:
				_label(Vector2(-size.x * 0.5, size.y + 16.0 if hangs else -size.y - 6.0), "breaks: " + (_value("contents", null) as PackedScene).resource_path.get_file().get_basename())
		"switch":
			draw_circle(Vector2.ZERO, 27, Color("1f1830"))
			draw_arc(Vector2.ZERO, 27, 0, TAU, 48, Color("b89b78"), 3.0, true)
			draw_circle(Vector2.ZERO, 16, Color("bcd0ff"))
			draw_circle(Vector2(9, 0), 14, Color("1f1830"))
		"glass":
			var half := float(_value("length", 124.0)) * 0.5
			draw_set_transform(Vector2.ZERO, axis.angle() + PI * 0.5)
			draw_texture_rect(DECK, Rect2(-half - 8, -4, half * 2 + 16, 17), false, Color(0.80, 0.74, 0.92))
			draw_rect(Rect2(-half, -5, half * 2, 6), Color("9fc0ff"))
			draw_set_transform(Vector2.ZERO)
			_arrow(axis, 10, 40)
		"phase":
			var solid := not bool(_value("solid_when_powered", true))
			PAINTED.ledge(self, Rect2(Vector2.ZERO, size), PAINTED.MASONRY, Color(0.62, 0.56, 0.72, 0.9 if solid else 0.35), Color(1, 0.9, 0.75, 0.9 if solid else 0.35))
			_label(Vector2(4, -6), "solid until powered" if solid else "solid when powered")
		"lightbridge":
			draw_rect(Rect2(-13, -10, 26, 32), Color("2a2036"))
			draw_rect(Rect2(-13, -10, 26, 32), Color("b99a72"), false, 3.0)
			draw_circle(Vector2(0, 6), 7.0, Color("dbe8ff"))
			draw_line(axis * 16 + Vector2(0, 6), axis * 220 + Vector2(0, 6), Color(0.60, 0.74, 1.0, 0.5), 12.0)
		"emitter":
			draw_circle(Vector2.ZERO, 25, Color("231b31"))
			draw_arc(Vector2.ZERO, 24, 0, TAU, 40, Color("b99a72"), 4.0, true)
			draw_circle(Vector2.ZERO, 14, Color("f1eaff"))
			_arrow(axis, 28, 90)
		"receiver":
			var art: Texture2D = OPTICS.texture("receiver")
			if art != null:
				draw_texture_rect(art, Rect2(-32, -39, 64, 78), false)
			else:
				draw_arc(Vector2.ZERO, 24, 0, TAU, 40, Color("c6aa79"), 4.0, true)
