extends Node2D
const ATMOSPHERE := preload("res://effects/atmosphere_layer.gd")
var failures := 0
func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1
func _ready() -> void:
	_run.call_deferred()
func settle() -> void:
	for i in 12:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
func _run() -> void:
	var tex := load("res://art/weighed_door/hall_background.jpg") as Texture2D
	check(tex != null and tex.get_size() == Vector2(2400,1230), "original hall texture imports")
	if tex == null:
		await preload("res://tests/test_shutdown.gd").finish(self, 1)
		return
	var picture := Sprite2D.new()
	picture.texture = tex
	picture.centered = false
	picture.scale = Vector2(2.0/3.0,2.0/3.0)
	add_child(picture)
	var camera := Camera2D.new()
	camera.position = Vector2(640,360)
	add_child(camera)
	var atmosphere := ATMOSPHERE.new()
	atmosphere.light_world_positions = PackedVector2Array([Vector2(320,120),Vector2(920,110),Vector2(1280,130)])
	atmosphere.ray_intensity = 0.24
	atmosphere.ray_spread = 0.12
	atmosphere.smoke_opacity = 0.12
	atmosphere.ambient_profile = "conservatory"
	atmosphere.ambient_bounds = Rect2(0,0,1600,820)
	add_child(atmosphere)
	var hud := CanvasLayer.new()
	hud.layer = 2
	add_child(hud)
	var indicator := ColorRect.new()
	indicator.color = Color(0.9,0.2,0.4)
	indicator.position = Vector2(16,16)
	indicator.size = Vector2(40,40)
	hud.add_child(indicator)
	await settle()
	check(atmosphere._noise.get_image() != null, "noise generated")
	check(atmosphere.get_child_count() == 2, "two shader overlays")
	check(is_instance_valid(atmosphere._ambient) and atmosphere._ambient.is_processing(),"themed ambient runs in visible atmosphere")
	for child in atmosphere.get_children():
		check(child.size.is_equal_approx(get_viewport_rect().size) and child.mouse_filter == Control.MOUSE_FILTER_IGNORE, "overlay covers viewport and ignores input")
	atmosphere.hide()
	await settle()
	check(not atmosphere._ambient.is_processing(),"hidden atmosphere sleeps")
	var off := get_viewport().get_texture().get_image()
	atmosphere.show()
	await settle()
	var on := get_viewport().get_texture().get_image()
	var changed := 0
	for y in range(100,on.get_height(),8):
		for x in range(0,on.get_width(),8):
			if Vector3(on.get_pixel(x,y).r,on.get_pixel(x,y).g,on.get_pixel(x,y).b).distance_to(Vector3(off.get_pixel(x,y).r,off.get_pixel(x,y).g,off.get_pixel(x,y).b)) > 0.015:
				changed += 1
	check(changed > 100, "actual rendered pixels change: %d samples" % changed)
	check(on.get_pixel(30,30).is_equal_approx(off.get_pixel(30,30)), "HUD is unaffected by atmospheric shaders")
	var before: Vector2 = atmosphere._smoke.get_shader_parameter("world_origin")
	camera.position += Vector2(130,100)
	await settle()
	var after: Vector2 = atmosphere._smoke.get_shader_parameter("world_origin")
	check((after - before).is_equal_approx(Vector2(130,100)), "fog world coordinates follow camera")
	var expected_uv := (get_viewport().get_canvas_transform() * atmosphere.light_world_positions[0]) / get_viewport_rect().size
	check(atmosphere._rays.get_shader_parameter("light_pos_1").is_equal_approx(expected_uv), "godray sources follow camera")
	var extent: Vector2 = atmosphere._rays.get_shader_parameter("world_extent")
	check(extent.is_equal_approx(atmosphere._smoke.get_shader_parameter("world_extent")),"rays and fog share world-space aspect and zoom")
	var capture := OS.get_environment("GHOST_GIRL_CAPTURE_DIR")
	if not capture.is_empty():
		off.save_png(capture.path_join("Atmosphere_Off.png"))
		on.save_png(capture.path_join("Atmosphere_On.png"))
	print("RESULT %d failures" % failures)
	await preload("res://tests/test_shutdown.gd").finish(self, failures)
