extends Node
## Checks the physical floor against measured features of the original painting.
var failures := 0
func _ready() -> void:
	_run.call_deferred()
func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ")+label)
	if not ok:
		failures += 1
func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
func _run() -> void:
	var capture := OS.get_environment("GHOST_GIRL_ALIGNMENT_CAPTURE")
	if not capture.is_empty() and DisplayServer.get_name()!="headless":
		RenderingServer.render_loop_enabled = false
	var room := load("res://rooms/lantern_bride.tscn").instantiate() as Room
	add_child(room)
	await frames(40)
	var painting := room.get_node("HallPainting") as TextureRect
	var left := room.get_node("FloorLeft") as Block
	var right := room.get_node("FloorRight") as Block
	var player := room.get_node("Player") as Player
	var receiver := room.get_node("Receiver") as Node2D
	# Measured on 2400x1230 source: both checkerboard surfaces have a
	# usable central tread at source y=894 (596 world units at 2/3 scale).
	var tread_y := painting.position.y + painting.size.y * (894.0/1230.0)
	print("ALIGNMENT painted tread=",tread_y," left=",left.position.y," right=",right.position.y," receiver=",receiver.position.y," player=",player.position.y)
	check(painting.texture.get_size()==Vector2(2400,1230) and painting.size==Vector2(1600,820),"original painting and proportions retained")
	check(absf(left.position.y-tread_y)<=3.0 and absf(right.position.y-tread_y)<=3.0,"painted tread matches both physical floors")
	check(player.is_on_floor() and absf(player.position.y-tread_y)<=3.0,"grounded player is on visible tread")
	check(absf(receiver.position.y-tread_y)<=3.0,"receiver base rests on visible tread")
	check(absf(painting.position.x+painting.size.x*(1140.0/2400.0)-left.position.x-left.size.x)<=6.0 and absf(painting.position.x+painting.size.x*(1590.0/2400.0)-right.position.x)<=6.0,"painted gap remains horizontally registered")
	check(Rect2(room.camera_bounds).encloses(Rect2(painting.position,painting.size)) and Rect2(painting.position,painting.size).encloses(Rect2(room.camera_bounds)),"camera bounds match painting extent")
	if not capture.is_empty() and DisplayServer.get_name()!="headless":
		# Leave the real HUD, atmosphere and room layers visible. Walk to
		# the near bank in ordinary input, then show the opposite shore.
		Input.action_press("move_right")
		for i in 180:
			if player.position.x>=665.0:
				break
			await frames(1)
		Input.action_release("move_right")
		await frames(12)
		RenderingServer.render_loop_enabled = true
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var image := get_viewport().get_texture().get_image()
		check(image.save_png(capture)==OK,"actual room screenshot saved")
		# Reposition only for the far-bank visual inspection. Full input-only
		# solutions are exercised by lantern_art_test and lantern_bride_test.
		RenderingServer.render_loop_enabled = false
		player.global_position = Vector2(1370,620)
		player.velocity = Vector2.ZERO
		await frames(40)
		check(player.is_on_floor(),"far bank also supports player")
		player.get_node("Camera2D").reset_smoothing()
		RenderingServer.render_loop_enabled = true
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var far_image := get_viewport().get_texture().get_image()
		check(far_image.save_png(capture.get_basename()+"_right.png")==OK,"actual far bank screenshot saved")
	print("RESULT %d failures" % failures)
	await preload("res://tests/test_shutdown.gd").finish(self,failures)
