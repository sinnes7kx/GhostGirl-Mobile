extends RefCounted
## A small immutable 2D mesh gives the shader vertices across the painting.
## UVs use the entire original PNG, with a stationary center clasp.
const COLS := 16
const ROWS := 12
static var _cache: Dictionary = {}
static func build(pivot_y: float) -> ArrayMesh:
	if _cache.has(pivot_y):
		return _cache[pivot_y] as ArrayMesh
	var vertices := PackedVector2Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	for y in range(ROWS+1):
		for x in range(COLS+1):
			var uv := Vector2(float(x)/float(COLS),float(y)/float(ROWS))
			uvs.append(uv)
			vertices.append(uv-Vector2(0.5,pivot_y))
	for y in ROWS:
		for x in range(COLS-1,-1,-1):
			var a := y*(COLS+1)+x
			var b := a+1
			var c := a+COLS+1
			var d := c+1
			indices.append_array(PackedInt32Array([a,c,b,b,c,d]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{},Mesh.ARRAY_FLAG_USE_2D_VERTICES)
	_cache[pivot_y] = mesh
	return mesh
