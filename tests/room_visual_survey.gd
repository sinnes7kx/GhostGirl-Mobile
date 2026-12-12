extends Node
## Graphical survey of actual campaign rooms; no forced solves or save changes.
var failures := 0

func _ready() -> void:
	_run.call_deferred()

func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func capture(path: String) -> void:
	RenderingServer.render_loop_enabled = true
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var pixels := get_viewport().get_texture().get_image()
	RenderingServer.render_loop_enabled = false
	if pixels==null or pixels.is_empty():
		failures += 1
		print("FAIL empty frame ",path)
		return
	# Reject a uniform blank frame. This is a basic rendering smoke test,
	# not proof of correct art, alignment, or lighting.
	var colors := {}
	for y in range(0,pixels.get_height(),maxi(1,floori(float(pixels.get_height())/16.0))):
		for x in range(0,pixels.get_width(),maxi(1,floori(float(pixels.get_width())/24.0))):
			colors[pixels.get_pixel(x,y).to_html()] = true
	if colors.size()<8 or pixels.save_png(path)!=OK:
		failures += 1
		print("FAIL blank or unsaved frame ",path)
	else:
		print("PASS actual render ",path.get_file())

func _run() -> void:
	var directory := OS.get_environment("GHOST_ROOM_SURVEY_DIR")
	if directory.is_empty() or DisplayServer.get_name()=="headless":
		print("FAIL graphical survey requires display and GHOST_ROOM_SURVEY_DIR")
		await preload("res://tests/test_shutdown.gd").finish(self,1)
		return
	if DirAccess.make_dir_recursive_absolute(directory)!=OK:
		print("FAIL cannot create survey directory")
		await preload("res://tests/test_shutdown.gd").finish(self,1)
		return
	RenderingServer.render_loop_enabled = false
	for room_id in StopwatchRecords.ROOMS:
		var resource := load(StopwatchRecords.scene_path(room_id)) as PackedScene
		if resource==null:
			failures += 1
			print("FAIL missing scene ",room_id)
			continue
		var room := resource.instantiate() as Room
		add_child(room)
		# Allow title, camera and environment effects to settle.
		await frames(190)
		await capture(directory.path_join(room_id+"_spawn.png"))
		# A separate survey camera reveals the complete room, without
		# teleporting the actual player or altering authored camera settings.
		var camera := Camera2D.new()
		camera.name = "SurveyCamera"
		room.add_child(camera)
		camera.position = Rect2(room.bounds).get_center()
		var extent := get_viewport().get_visible_rect().size
		var ratio := minf(extent.x/maxf(1.0,room.bounds.size.x),extent.y/maxf(1.0,room.bounds.size.y))*0.94
		camera.zoom = Vector2.ONE*ratio
		camera.make_current()
		camera.force_update_scroll()
		await frames(5)
		await capture(directory.path_join(room_id+"_overview.png"))
		room.queue_free()
		await frames(4)
	RenderingServer.render_loop_enabled = true
	print("RESULT %d failures" % failures)
	await preload("res://tests/test_shutdown.gd").finish(self,failures)
