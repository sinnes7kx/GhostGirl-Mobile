extends Node2D
## Graphical regression: use the actual serialized room materials, no manual
## angle updates and no puzzle activation.
var failures := 0
func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1
func _ready() -> void:
	_run.call_deferred()
func settle() -> void:
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
func _run() -> void:
	var packed := load("res://rooms/second_hand.tscn") as PackedScene
	if packed == null:
		get_tree().quit(1)
		return
	var room := packed.instantiate()
	var regions: Array[Rect2] = []
	for name_of_node in ["HallPainting", "BackgroundCog0", "BackgroundCog1", "BackgroundCog2"]:
		var art := room.get_node(name_of_node) as TextureRect
		room.remove_child(art)
		add_child(art)
		if name_of_node != "HallPainting":
			regions.append(art.get_rect())
	# The puzzle root never enters the tree; no activation or art script runs.
	room.free()
	var camera := Camera2D.new()
	camera.position = Vector2(800,410)
	var viewport_size := get_viewport_rect().size
	camera.zoom = Vector2.ONE * minf(viewport_size.x / 1600.0, viewport_size.y / 820.0)
	add_child(camera)
	await settle()
	var before := get_viewport().get_texture().get_image()
	await get_tree().create_timer(1.5).timeout
	await settle()
	var after := get_viewport().get_texture().get_image()
	var changed := [0,0,0]
	var outside := 0
	var inverse := get_viewport().get_canvas_transform().affine_inverse()
	for y in range(0,after.get_height(),4):
		for x in range(0,after.get_width(),4):
			if before.get_pixel(x,y).is_equal_approx(after.get_pixel(x,y)):
				continue
			var p := inverse * (Vector2(x,y) * viewport_size / Vector2(after.get_size()))
			var inside := false
			for i in regions.size():
				if regions[i].has_point(p):
					changed[i] += 1
					inside = true
			if not inside:
				outside += 1
	for i in changed.size():
		check(changed[i] > 50, "cog %d moves without puzzle activation (%d changed samples)" % [i,changed[i]])
	check(outside == 0, "artwork outside cog regions remains stationary")
	print("RESULT %d failures" % failures)
	get_tree().quit(1 if failures else 0)
