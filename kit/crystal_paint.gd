@tool
extends RefCounted
## Cuts the painted amethyst of `prism.png` into a cluster of crystals, and every
## crystal into the shards it will break into. The seams between the shards are
## there from the start: moonlight shows through them, so it looks ready to break.
const OPTICS := preload("res://art/reflections/optics_source.gd")
const GLOW := preload("res://art/effects/moon_glow.tres")
## The crystal alone, without its iron mount, in pixels of the painting.
const OUTLINE := [Vector2(142.6, 1), Vector2(208, 83), Vector2(209, 213), Vector2(46, 213), Vector2(46.5, 101)]
const AREA := Rect2(45, 0, 165, 213)
## An even part of the painting, for the light behind the seams.
const CLEAR := Rect2(86, 112, 92, 88)
const SEAM := 0.9
static var ART: Texture2D = OPTICS.texture("prism")
const ROOT := 0.17   ## what stays in the stone when it breaks, as a part of the height

## Each entry is [across, height, width, lean, in front] in parts of the size.
const CLUSTER := [[-0.25, 0.74, 0.42, -0.10, false], [0.25, 0.86, 0.42, 0.09, false], [0.0, 1.0, 0.80, 0.0, true], [-0.34, 0.33, 0.26, -0.09, true], [0.35, 0.26, 0.24, 0.08, true]]

static func _h(i: int, salt: int) -> float:
	return fposmod(sin(float(i) * 12.9898 + float(salt) * 78.233) * 43758.5453, 1.0)

## Where a point of the painting lies on a crystal of the cluster.
static func _place(at: Vector2, form: Array, size: Vector2, hanging: bool) -> Vector2:
	var u := (at.x - AREA.get_center().x) / AREA.size.x
	var up := 1.0 - at.y / AREA.size.y
	var tall: float = size.y * form[1]
	var x: float = size.x * form[0] + u * size.x * form[2] + up * size.x * form[3]
	return Vector2(x, up * tall * (1.0 if hanging else -1.0))

## Shards are dictionaries: points (about the middle), uvs, at, front, glass, root.
static func shards(size: Vector2, hanging: bool) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for c in CLUSTER.size():
		var form: Array = CLUSTER[c]
		var columns := 3 if c == 2 else 2
		var rows := clampi(roundi(size.y * float(form[1]) / 30.0), 3, 9)
		for row in rows:
			for column in columns:
				var cell := PackedVector2Array()
				for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
					var knot := Vector2i(column, row) + corner
					var salt := c * 100 + knot.x * 10 + knot.y
					var part := Vector2(float(knot.x) / columns, float(knot.y) / rows)
					if knot.x > 0 and knot.x < columns:
						part.x += (_h(salt, 1) - 0.5) * 0.7 / columns
					if knot.y > 0 and knot.y < rows:
						part.y += (_h(salt, 2) - 0.5) * 0.8 / rows
					cell.append(AREA.position + part * AREA.size)
				for piece in Geometry2D.intersect_polygons(cell, PackedVector2Array(OUTLINE)):
					var shard := _shard(piece, form, size, hanging)
					if not shard.is_empty():
						shard["front"] = form[4]
						shard["glass"] = c == 2
						shard["root"] = row == rows - 1 and absf(shard.at.y) < size.y * ROOT
						found.append(shard)
	return found

static func _shard(piece: PackedVector2Array, form: Array, size: Vector2, hanging: bool) -> Dictionary:
	var points := PackedVector2Array()
	var uvs := PackedVector2Array()
	var middle := Vector2.ZERO
	for p in piece:
		points.append(_place(p, form, size, hanging))
		uvs.append(p / ART.get_size())
		middle += points[-1] / piece.size()
	for i in points.size():
		var arm := points[i] - middle
		points[i] = arm * maxf(0.4, 1.0 - SEAM / maxf(1.0, arm.length()))
	if Geometry2D.triangulate_polygon(points).is_empty():
		return {}
	return {"points": points, "uvs": uvs, "at": middle}

## The light inside: each whole crystal once, seen only through the seams.
static func light(item: CanvasItem, size: Vector2, hanging: bool, front: bool, tint: Color) -> void:
	for form: Array in CLUSTER:
		if form[4] != front:
			continue
		var points := PackedVector2Array()
		var uvs := PackedVector2Array()
		for p: Vector2 in OUTLINE:
			points.append(_place(p, form, size, hanging))
			uvs.append((CLEAR.position + (p - AREA.position) / AREA.size * CLEAR.size) / ART.get_size())
		item.draw_colored_polygon(points, tint, uvs, ART)

static func draw_shard(item: CanvasItem, shard: Dictionary, tint: Color) -> void:
	item.draw_colored_polygon(shard.points, tint, shard.uvs, ART)

## The whole cluster at rest, for the editor.
static func preview(item: CanvasItem, size: Vector2, hanging: bool) -> void:
	for front: bool in [false, true]:
		light(item, size, hanging, front, Color(2.0, 1.8, 2.2))
		for shard in shards(size, hanging):
			if shard.front == front:
				item.draw_set_transform(shard.at)
				draw_shard(item, shard, Color.WHITE)
		item.draw_set_transform(Vector2.ZERO)
