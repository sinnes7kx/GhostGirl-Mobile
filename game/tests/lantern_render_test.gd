extends Node
## Graphical fixture of the actual campaign scene, not a stand-in.
var failures := 0
func _ready() -> void:
	_run.call_deferred()
func check(ok: bool,label: String) -> void:
	print(("PASS " if ok else "FAIL ")+label)
	if not ok:
		failures += 1
func settle(n: int) -> void:
	for i in n:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
func place(cargo: Crate,at: Vector2) -> void:
	cargo.global_position = at
	PhysicsServer2D.body_set_state(cargo.get_rid(),PhysicsServer2D.BODY_STATE_TRANSFORM,Transform2D(0.0,at))
	cargo.linear_velocity = Vector2.ZERO
func _run() -> void:
	var room := load("res://rooms/lantern_bride.tscn").instantiate() as Room
	add_child(room)
	await settle(20)
	var player := room.get_node("Player") as Player
	var cargo := room.get_node("Crate") as Crate
	player.global_position = Vector2(1400,620)
	player.velocity = Vector2.ZERO
	# Isolate world presentation from unrelated UI and moving fog.
	room.get_node("HUD").hide()
	room.get_node("Atmosphere").hide()
	await settle(100)
	var vp := get_viewport()
	var dark := vp.get_texture().get_image()
	var canvas := vp.get_canvas_transform()
	var probe := canvas*Vector2(1290,475)
	var size := Vector2(dark.get_size())
	var px := Vector2i(clampf(probe.x,0,size.x-1),clampf(probe.y,0,size.y-1))
	check(probe.x>=0 and probe.x<size.x and probe.y>=0 and probe.y<size.y,"shrine lighting probe visible")
	place(cargo,Vector2(1240,598))
	await settle(100)
	var lit := vp.get_texture().get_image()
	var brighter := 0
	for y in range(maxi(0,px.y-36),mini(lit.get_height(),px.y+36),3):
		for x in range(maxi(0,px.x-36),mini(lit.get_width(),px.x+36),3):
			if lit.get_pixel(x,y).get_luminance()>dark.get_pixel(x,y).get_luminance()+0.025:
				brighter += 1
	check(brighter>50,"actual shrine pixels brighten: %d samples" % brighter)
	var capture := OS.get_environment("GHOST_GIRL_CAPTURE_DIR")
	if not capture.is_empty():
		dark.save_png(capture.path_join("Lantern_Bride_Dark.png"))
		lit.save_png(capture.path_join("Lantern_Bride_Lit.png"))
	var gate := room.get_node("Gate") as Gate
	# Stop the room controller so this isolated reversal test owns the state.
	room.set_physics_process(false)
	gate.set_open(false)
	await settle(7)
	var before := gate._lift
	gate.set_open(true)
	await settle(2)
	check(gate._lift>=before-0.1,"gate reverses without competing closing motion")
	gate.set_open(false)
	await settle(50)
	check(absf(gate._lift)<0.1 and not gate.is_open,"interrupted gate returns to exact closed pose")
	print("RESULT %d failures" % failures)
	await preload("res://tests/test_shutdown.gd").finish(self,failures)
