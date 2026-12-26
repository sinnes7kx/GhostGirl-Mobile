extends Node
## The room may shift behind her, never under her.
var failures := 0
func _ready() -> void:
	_run.call_deferred()
func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1
func _run() -> void:
	var room := load("res://rooms/weighed_door.tscn").instantiate() as Room
	add_child(room)
	var art := room.get_node("PaintedRoom") as PaintedDepth
	check(art.visible and not (room.get_node("HallPainting") as TextureRect).visible, "The room with depth is the one shown")
	var nearest := 1.0
	var deepest := 0.0
	var triangles := 0
	for layer: MeshInstance2D in art.get_children():
		check(layer.texture != null and layer.mesh != null and layer.material == art.relief, "%s is painted and shares the relief" % layer.name)
		var arrays := layer.mesh.surface_get_arrays(0)
		var points: Variant = arrays[Mesh.ARRAY_VERTEX]
		var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
		triangles += (arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
		for i in colors.size():
			var behind := colors[i].r + colors[i].g / 255.0 - 0.25
			var at := Vector2(points[i].x, points[i].y)
			nearest = minf(nearest, behind)
			deepest = maxf(deepest, behind)
			if layer.name != &"Front":
				continue
			var on_ledge := Rect2(390, 330, 165, 20).has_point(at)
			var on_face := Rect2(0, 631, 760, 100).has_point(at) or Rect2(1060, 631, 540, 100).has_point(at)
			if (on_ledge or on_face) and absf(behind) > 0.012:
				check(false, "Stone she stands on holds still at %s (%.3f)" % [at, behind])
	check(nearest < 0.0 and deepest > 0.4, "Roses stand in front of her and the moon far behind")
	check(triangles < 30000, "Light enough for phones: %d triangles" % triangles)
	var player := room.get_node("Player") as Player
	var widest := 0.0
	for x: float in [60.0, 800.0, 1540.0]:
		player.global_position.x = x
		for i in 60:
			await get_tree().process_frame
		var eye: Vector2 = art.relief.get_shader_parameter("eye")
		widest = maxf(widest, absf(eye.x))
		check(absf(eye.x) <= art.reach.x and absf(eye.y) <= art.reach.y, "The view stays inside the painted edge at %d" % x)
	check(widest > 60.0, "The room turns as she crosses it")
	room.queue_free()
	await get_tree().process_frame
	print("RESULT %d failures" % failures)
	await preload("res://tests/test_shutdown.gd").finish(self, failures)
