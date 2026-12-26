extends Node
var failures := 0
var _captured_swing := false
var _captured_lift := false

func capture(label: String) -> void:
	var folder := OS.get_environment("GHOST_GIRL_CAPTURE_DIR")
	if folder.is_empty() or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var result := get_viewport().get_texture().get_image().save_png(folder.path_join("GhostGirl_LongChain_"+label+".png"))
	if result != OK:
		push_warning("Capture failed: "+label)

func _ready() -> void:
	_run.call_deferred()
func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1
func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
func move_to(p: Player, x: float, limit: int = 450) -> void:
	var action := "move_right" if x > p.position.x else "move_left"
	Input.action_press(action)
	for i in limit:
		await frames(1)
		if (p.position.x >= x if action == "move_right" else p.position.x <= x):
			break
	Input.action_release(action)
	await frames(12)
func tap(action: String) -> void:
	Input.action_press(action)
	await frames(2)
	Input.action_release(action)
func swing(p: Player, direction: int, ring: HookRing, landing: float) -> bool:
	var action := "move_right" if direction > 0 else "move_left"
	await tap("hook")
	Input.action_press(action)
	var released := false
	for i in 400:
		await frames(1)
		if direction < 0 and not _captured_swing and p.hook_state == Player.Hook.SWINGING and absf(p.position.x-ring.position.x) < 70.0:
			_captured_swing = true
			await capture("UpperSwing")
		if not released and p.hook_state == Player.Hook.SWINGING and p.hook_target == ring and (p.position.x-ring.position.x)*direction > 50 and p.velocity.x*direction > 0:
			await tap("jump")
			released = true
		if released and (p.position.x-landing)*direction >= 0 and p.is_on_floor():
			break
	Input.action_release(action)
	await frames(12)
	return released
func _run() -> void:
	var previous := load("res://rooms/moon_lock.tscn").instantiate() as Room
	check(previous.get_node("HUD").next_room == "res://rooms/long_chain.tscn", "Level 5 connects to painted finale")
	previous.free()
	var room := load("res://rooms/long_chain.tscn").instantiate() as Room
	var watch := room.get_node("HiddenWatch")
	watch.save_path = "user://long_chain_test_watch.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(watch.save_path))
	add_child(room)
	var p := room.get_node("Player") as Player
	var lift := room.get_node("MoonLift") as MoonLift
	var weight := room.get_node("Crate") as Crate
	var low := room.get_node("LowerRing") as HookRing
	var high := room.get_node("UpperRing") as HookRing
	await frames(15)
	check(p.is_on_floor() and not lift.powered and not high.visible, "starts on lower west; lift and upper ring dormant")
	await capture("LowerGallery")
	room._on_exit()
	check(not room.is_solved, "cannot bypass finale circuit")
	await move_to(p,245)
	await tap("hand")
	await frames(50)
	check(p.carried == weight, "real input picks up counterweight")
	await move_to(p,720)
	await frames(12)
	await tap("hand")
	await frames(150)
	print("throw ",weight.position," p ",p.position)
	check(room.counterweight_ready and not lift.powered and p.carried == null, "throw latches counterweight but does not power lift remotely")
	check(p.candidate == low, "lower anchor selectable")
	var released := await swing(p,1,low,1090)
	print("lower crossing ",p.position)
	check(released and room.lower_crossed and lift.powered, "first real swing unlocks lift")
	await move_to(p,1325)
	check(watch.collected, "optional east alcove watch collected")
	await move_to(p,1460)
	if not lift.has_rider():
		Input.action_press("jump")
		Input.action_press("move_right")
		for i in 45:
			await frames(1)
			if p.position.x >= 1460:
				break
		Input.action_release("move_right")
		Input.action_release("jump")
	await frames(60)
	for i in 420:
		if lift.phase >= 0.999:
			break
		if not _captured_lift and lift.phase > 0.45:
			_captured_lift = true
			await capture("LiftRide")
		await frames(1)
	print("lift ",p.position," deck ",lift.position)
	check(lift.phase >= 0.999 and p.is_on_floor() and p.position.y < 400, "ride to upper floor")
	await move_to(p,1210)
	await tap("spell")
	await frames(50)
	await capture("MoonSeal")
	print("cast ",p.position," reveal ",room.upper_revealed)
	check(high.visible and room.upper_revealed, "left-facing spell reveals return anchor")
	await frames(410)
	check(high.visible and room.upper_revealed, "revealed return anchor remains available")
	await tap("spell")
	await frames(50)
	check(high.visible, "recast leaves the upper route available")
	await move_to(p,1085)
	check(p.candidate == high, "upper anchor selectable")
	released = await swing(p,-1,high,720)
	print("upper crossing ",p.position)
	check(released and room.upper_crossed and room.get_node("Gate").is_open, "reverse swing opens upper west exit")
	await move_to(p,60)
	check(room.is_solved, "real exit solves painted finale")
	var save_path: String = watch.save_path
	room.queue_free()
	await frames(2)
	var replay := load("res://rooms/long_chain.tscn").instantiate() as Room
	replay.get_node("HiddenWatch").save_path = save_path
	add_child(replay)
	await frames(10)
	check(not replay.counterweight_ready and not replay.lower_crossed and not replay.upper_crossed and not replay.get_node("MoonLift").powered and not replay.get_node("Gate").is_open, "replay resets finale mechanisms")
	check(replay.get_node("HiddenWatch").collected, "watch persists across replay")
	if not OS.get_environment("GHOST_GIRL_CAPTURE_DIR").is_empty() and DisplayServer.get_name() != "headless":
		# An engine-rendered level overview, not the normal follow camera.
		var rp: Player = replay.get_node("Player")
		rp._cam.enabled = false
		replay.get_node("HUD").hide()
		var overview := Camera2D.new()
		overview.position = Vector2(800,490)
		overview.zoom = Vector2(0.60,0.60)
		replay.add_child(overview)
		overview.make_current()
		await frames(5)
		await capture("Overview")
	replay.queue_free()
	await frames(2)
	await _skip_fixture()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
	print("RESULT %d failures" % failures)
	await preload("res://tests/test_shutdown.gd").finish(self, failures)

## The clever way up: from the lower ring onto the broken ledge, then over the cut end of the catwalk.
func _skip_fixture() -> void:
	var room := load("res://rooms/long_chain.tscn").instantiate() as Room
	add_child(room)
	var p := room.get_node("Player") as Player
	var gate := room.get_node("Gate") as Gate
	var low := room.get_node("LowerRing") as HookRing
	await frames(10)
	p.global_position = Vector2(300,390)
	await frames(30)
	check(not room.skipped and not gate.is_open,"standing upstairs without the swing opens nothing")
	p.global_position = Vector2(620,850)
	await frames(10)
	await tap("hook")
	for i in 60:
		if p.hook_state == Player.Hook.SWINGING:
			break
		await frames(1)
	check(p.hook_state == Player.Hook.SWINGING and p.hook_target == low,"the lower ring holds her")
	await frames(3)
	p.global_position = Vector2(716,508)
	p.velocity = Vector2.ZERO
	p.release_hook(false)
	await frames(20)
	check(p.is_on_floor() and absf(p.position.y-512.0) < 4.0 and not room.skipped,"the broken ledge carries her, but is not the way out yet")
	Input.action_press("jump")
	await frames(16)
	Input.action_press("move_left")
	await frames(12)
	Input.action_release("jump")
	await frames(30)
	Input.action_release("move_left")
	await frames(4)
	check(room.skipped and gate.is_open and not room.get_node("MoonLift").powered,"over the cut end: the gate opens without the finale circuit")
	await move_to(p,60)
	check(room.is_solved and room.off_route,"and the room knows it was not the intended way")
	room.queue_free()
	await frames(2)
