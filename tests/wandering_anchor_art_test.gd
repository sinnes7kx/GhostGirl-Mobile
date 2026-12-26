extends Node
var failures := 0
func _ready() -> void:
	_run.call_deferred()
func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ")+label)
	if not ok:
		failures += 1
func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
func capture(folder: String, name: String) -> void:
	if folder.is_empty() or DisplayServer.get_name()=="headless":
		return
	await RenderingServer.frame_post_draw
	check(get_viewport().get_texture().get_image().save_png(folder.path_join(name+".png"))==OK,"actual render "+name)
func _run() -> void:
	var folder := OS.get_environment("GHOST_ANCHOR_CAPTURE")
	var room := load("res://rooms/wandering_anchor.tscn").instantiate() as Room
	add_child(room)
	await frames(10)
	var backdrop = room.get_node("RoseClocktower")
	var pendulum = room.get_node("GreatPendulum")
	var layout = room.get_node("LayoutArt")
	var painting_present := ResourceLoader.exists(backdrop.ART_PATH,"Texture2D")
	var bob_present := ResourceLoader.exists(pendulum.bob_art_path,"Texture2D")
	check((backdrop.painting!=null)==painting_present,"painting loads when installed; masonry fallback otherwise")
	check(pendulum.bob_art_path=="res://art/wandering_anchor/rose_pendulum.webp" and pendulum._bob_art!=null,"the rose pendulum hangs here, never the plain weight")
	check((pendulum._bob_art!=null)==bob_present,"room-specific bob loads when installed; original fallback otherwise")
	if painting_present:
		check(backdrop.painting.get_size()==Vector2(1600,1450) and backdrop.AREA==Rect2(room.bounds),"painting matches native room bounds")
	if bob_present:
		check(is_equal_approx(pendulum.custom_bob_rect().size.aspect(),pendulum._bob_art.get_size().aspect()),"supplied sprite retains aspect ratio")
	check(backdrop.z_index<pendulum.z_index and pendulum.z_index<layout.z_index,"pendulum behind all playable gallery art")
	check(pendulum.position==Vector2(820,-150) and pendulum.rod_length==1020.0 and pendulum.swing_degrees==13.0 and pendulum.period==4.0,"original suspension and swing parameters retained")
	check(pendulum.get_child_count()==0 and not pendulum.is_in_group("hook_target"),"pendulum has no collision or hook target")
	var west := room.get_node("WestGallery") as Block
	var east := room.get_node("EastGallery") as Block
	check(layout.floors.size()==5 and west.position.x+west.size.x==760.0 and east.position==Vector2(1060,620) and west.position.y==620.0,"both galleries and the gap she swings over retained")
	var initial: float = pendulum.rotation
	await frames(45)
	check(absf(pendulum.rotation-initial)>0.02 and absf(pendulum.rotation)<=deg_to_rad(13.0)+0.001,"original swing motion continues")
	check(room.get_node("Ring").position==Vector2(1370,300) and room.stage==0,"functional moving anchor remains separate")
	var default_bob := load("res://props/pendulum.tscn").instantiate() as Node2D
	add_child(default_bob)
	check(default_bob.get("_bob_art")==null,"other pendulums retain default Gothic weight")
	default_bob.queue_free()
	if not folder.is_empty() and DisplayServer.get_name()!="headless":
		await frames(10)
		await capture(folder,"01_spawn")
		var camera := Camera2D.new()
		room.add_child(camera)
		camera.position = Rect2(room.bounds).get_center()
		var extent := get_viewport().get_visible_rect().size
		camera.zoom = Vector2.ONE*minf(extent.x/1600.0,extent.y/1450.0)*0.96
		camera.make_current()
		camera.force_update_scroll()
		await frames(5)
		await capture(folder,"02_overview")
		# Let the original oscillation return near its centre for a clear close-up.
		for i in 240:
			if absf(pendulum.rotation)<0.015:
				break
			await frames(1)
		camera.position = Vector2(820,740)
		camera.zoom = Vector2.ONE
		camera.force_update_scroll()
		await frames(5)
		await capture(folder,"03_pendulum")
	print("RESULT %d failures" % failures)
	await preload("res://tests/test_shutdown.gd").finish(self,failures)
