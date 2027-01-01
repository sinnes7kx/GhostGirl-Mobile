extends RefCounted
## Painted headpieces bent round her head: the rings of the halos and the lace of the veil. Each is a flat painting;
## here every spot of it gets its place in the round, so that the near half passes in front of her and the far half behind.
## Lengths are in model units (62 world pixels), from the crown of her head: y up, her face towards +z.
const UNIT := 62.0
const TURNED := 55.0             ## degrees she is turned away from us on her sheets
const ABOVE := 11.0              ## degrees we look down on a ring; the paintings were seen from higher up
## middle, across, down: the ring in the painting, as shares of its width (middle.y of its height). radius, lift: round her head.
## turn: which way its front looks, in degrees from her face. split: where the far half ends, in shares of `down`.
## front: all of it stands on the near rim.
const RINGS := {
	"halo_thorn": {"middle": Vector2(0.515, 0.46), "across": 0.40, "down": 0.130, "radius": 0.19, "lift": 0.030, "turn": -40.0, "split": -0.1},
	"halo_moon": {"middle": Vector2(0.505, 0.505), "across": 0.43, "down": 0.140, "radius": 0.19, "lift": 0.025, "turn": 145.0, "split": 0.45},
	"halo_ink_spore": {"middle": Vector2(0.49, 0.50), "across": 0.335, "down": 0.085, "radius": 0.18, "lift": 0.028, "turn": -30.0, "split": 0.3},
	"halo_jade_caps": {"middle": Vector2(0.50, 0.53), "across": 0.37, "down": 0.050, "radius": 0.150, "lift": -0.035, "turn": -22.0, "split": 0.0, "front": true},
}
## span: degrees of her head the lace goes round. top: its upper edge below the crown. tall: height of the whole painting.
const VEILS := {"veil_black_lace": {"span": 215.0, "top": -0.012, "tall": 0.29}}
## Her hair from the crown down: how far below, half its width, half its depth, and where its middle lies.
const HAIR := [[0.0, 0.055, 0.055, -0.02], [0.02, 0.083, 0.084, -0.019], [0.04, 0.101, 0.106, -0.015], [0.07, 0.116, 0.129, -0.013],
	[0.10, 0.126, 0.142, -0.018], [0.14, 0.133, 0.145, -0.024], [0.22, 0.145, 0.145, -0.030], [0.40, 0.150, 0.150, -0.030]]
const COLUMNS := 48
const ROWS := 10
static var _cache := {}

static func has(id: String) -> bool:
	return RINGS.has(id) or VEILS.has(id)

static func _hair(below: float) -> Array:
	for i in range(1, HAIR.size()):
		if below <= HAIR[i][0] or i == HAIR.size() - 1:
			var k := clampf(inverse_lerp(HAIR[i - 1][0], HAIR[i][0], below), 0.0, 1.0)
			return [lerpf(HAIR[i - 1][1], HAIR[i][1], k), lerpf(HAIR[i - 1][2], HAIR[i][2], k), lerpf(HAIR[i - 1][3], HAIR[i][3], k)]
	return []

## Patches of the painting: each a grid of places with their spots on the picture.
static func _patches(id: String, dims: Vector2) -> Array:
	var out := []
	var tall := dims.y / dims.x
	if VEILS.has(id):
		var veil: Dictionary = VEILS[id]
		var at := PackedVector3Array()
		var uv := PackedVector2Array()
		for r in ROWS + 1:
			for c in COLUMNS + 1:
				var spot := Vector2(float(c) / COLUMNS, float(r) / ROWS)
				# The rose is on the side we see. Her eyes stay free: the lace rises towards her forehead.
				var angle := deg_to_rad((0.5 - spot.x) * float(veil.span))
				var below: float = float(veil.top) + spot.y * float(veil.tall) - 0.022 * cos(angle)
				var hair := _hair(below)
				var off := 0.020 + 0.006 * spot.y
				at.append(Vector3(sin(angle) * (hair[0] + off), -below, cos(angle) * (hair[1] + off) + hair[2]))
				uv.append(spot)
		out.append([at, uv])
		return out
	var ring: Dictionary = RINGS[id]
	var size: float = float(ring.radius) / float(ring.across)
	var turn := Basis(Vector3.UP, deg_to_rad(float(ring.turn)))
	for near: bool in ([true] if ring.get("front", false) else [true, false]):
		var at := PackedVector3Array()
		var uv := PackedVector2Array()
		for r in ROWS + 1:
			for c in COLUMNS + 1:
				# Closer together towards both ends, where the ring turns away.
				var u: float = 0.5 - 0.5 * cos(PI * c / COLUMNS)
				var x: float = (u - ring.middle.x) / ring.across
				var s := sqrt(maxf(0.0, 1.0 - x * x))
				var edge: float = ring.middle.y + float(ring.split) * float(ring.down) * s / tall
				if ring.get("front", false):
					edge = 0.0
				var v := lerpf(edge, 1.0, float(r) / ROWS) if near else lerpf(0.0, edge, float(r) / ROWS)
				var rise: float = -(v - ring.middle.y) * tall + (s if near else -s) * float(ring.down)
				at.append(turn * Vector3(x * ring.across * size, rise * size, (s if near else -s) * ring.across * size) + Vector3(0.0, ring.lift, HAIR[3][3]))
				uv.append(Vector2(u, v))
		out.append([at, uv])
	return out

static func _faces(at: PackedVector3Array, keep: Callable) -> PackedInt32Array:
	var out := PackedInt32Array()
	for r in ROWS:
		for c in COLUMNS:
			var a := r * (COLUMNS + 1) + c
			if keep.call((at[a] + at[a + COLUMNS + 2]) * 0.5):
				out.append_array([a, a + 1, a + COLUMNS + 1, a + 1, a + COLUMNS + 2, a + COLUMNS + 1])
	return out

## For the Wardrobe's 3D view.
static func solid(id: String, dims: Vector2) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	for patch: Array in _patches(id, dims):
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = patch[0]
		arrays[Mesh.ARRAY_TEX_UV] = patch[1]
		arrays[Mesh.ARRAY_INDEX] = _faces(patch[0], func(_at: Vector3) -> bool: return true)
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh

## As she is seen in the levels, in world pixels: what passes in front of her, or what is behind her.
static func flat(id: String, dims: Vector2, near: bool) -> ArrayMesh:
	var key := id + ("+" if near else "-")
	if _cache.has(key):
		return _cache[key]
	var mesh := ArrayMesh.new()
	var turn := Basis(Vector3.UP, deg_to_rad(TURNED))
	var middle: Vector3 = turn * Vector3(0.0, 0.0, HAIR[3][3])
	for patch: Array in _patches(id, dims):
		var seen := PackedVector2Array()
		for spot: Vector3 in patch[0]:
			var at := turn * spot
			seen.append(Vector2(at.x, -at.y + (at.z - middle.z) * sin(deg_to_rad(ABOVE))) * UNIT)
		var whole: bool = RINGS.get(id, {}).get("front", false)   # a diadem has no far half
		var faces := _faces(patch[0], func(spot: Vector3) -> bool: return near if whole else ((turn * spot).z > middle.z) == near)
		if faces.is_empty():
			continue
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = seen
		arrays[Mesh.ARRAY_TEX_UV] = patch[1]
		arrays[Mesh.ARRAY_INDEX] = faces
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_FLAG_USE_2D_VERTICES)
	_cache[key] = mesh
	return mesh
