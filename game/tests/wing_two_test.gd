extends Node
var failures := 0
func _ready() -> void:
	_run.call_deferred()
func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1
func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
func move_to(p: Player,x: float, limit: int = 450) -> void:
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
func capture(label: String) -> void:
	var folder := OS.get_environment("GHOST_GIRL_CAPTURE_DIR")
	if folder.is_empty() or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(folder.path_join("GhostGirl_"+label+".png"))
func load_room(path: String, watch_path: String) -> Room:
	var room := load(path).instantiate() as Room
	room.get_node("HiddenWatch").save_path = watch_path
	add_child(room)
	return room
func _run() -> void:
	var path := "user://wing_two_test_watch.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var old := load("res://rooms/long_chain.tscn").instantiate() as Room
	check(old.get_node("HUD").next_room == "res://rooms/falling_weight.tscn", "finale connects to Wing II preview")
	old.free()
	var room := load_room("res://rooms/falling_weight.tscn",path)
	var p: Player = room.get_node("Player")
	var cargo: Crate = room.get_node("Crate")
	await frames(18)
	check(p.is_on_floor() and p.position.y < 400 and not room.receiver_latched, "start on upper gallery")
	room._on_exit()
	check(not room.is_solved, "cannot bypass falling weight puzzle")
	await move_to(p,265)
	await tap("hand")
	await frames(50)
	check(p.carried == cargo,"pick up weight")
	await move_to(p,560)
	await capture("FallingWeight_Upper")
	await tap("hand")
	await frames(175)
	print("weight ",cargo.position," p ",p.position," descended ",room.cargo_descended)
	check(room.cargo_descended and room.receiver_latched,"throw travels down opening and activates lower receiver")
	await move_to(p,800)
	await frames(65)
	check(p.is_on_floor() and p.position.y > 800,"descend to lower gallery")
	await capture("FallingWeight_Lower")
	await move_to(p,245)
	check(room.get_node("HiddenWatch").collected,"detour under upper floor collects watch")
	await move_to(p,1550)
	check(room.is_solved,"exit opens after weight circuit")
	check(room.get_node("HUD").next_room == "res://rooms/wandering_anchor.tscn", "room 7 links to room 8")
	room.queue_free()
	await frames(3)
	room = load_room("res://rooms/wandering_anchor.tscn",path)
	p = room.get_node("Player")
	var ring: HookRing = room.get_node("Ring")
	await frames(15)
	check(room.stage == 0 and not ring.is_in_group("hook_target") and p.position.y > 1050,"anchor initially parked; player starts on lower floor")
	await tap("spell")
	await frames(50)
	check(room.stage == 0 and room.entry_powered and room.get_node("EntryLift").powered,"lower spell powers first lift, not distant anchor")
	await move_to(p,220)
	Input.action_press("jump")
	Input.action_press("move_left")
	for i in 45:
		await frames(1)
		if p.position.x <= 100:
			break
	Input.action_release("move_left")
	Input.action_release("jump")
	await frames(330)
	print("entry lift ",p.position)
	check(p.is_on_floor() and absf(p.position.y-620)<8,"ride to central gallery")
	await capture("WanderingAnchor_Middle")
	await move_to(p,480)
	await tap("spell")
	await frames(45)
	check(room.stage == 1 and not ring.is_in_group("hook_target"),"cast moves anchor but cannot latch in transit")
	await frames(150)
	check(room.stage == 2 and ring.is_in_group("hook_target") and ring.position.is_equal_approx(Vector2(910,300)),"anchor docks and becomes targetable")
	await move_to(p,720)
	check(p.candidate == ring,"ring is auto target at west bank")
	await capture("WanderingAnchor_Docked")
	await tap("hook")
	Input.action_press("move_right")
	var released := false
	for i in 400:
		await frames(1)
		if not released and p.hook_state == Player.Hook.SWINGING and p.position.x > 960 and p.velocity.x > 0:
			await tap("jump")
			released = true
		if released and p.position.x >= 1090 and p.is_on_floor():
			break
	Input.action_release("move_right")
	await frames(12)
	print("cross ",p.position," stage ",room.stage)
	check(released and room.stage == 3,"cross using moved anchor")
	await move_to(p,1175)
	check(room.get_node("HiddenWatch").collected,"collect second watch")
	await move_to(p,1260)
	await tap("spell")
	await frames(220)
	check(room.stage == 5 and not room.get_node("Gate").is_open and room.get_node("ExitLift").powered and not ring.is_in_group("hook_target"),"east seal returns anchor and powers second lift")
	await capture("WanderingAnchor_East")
	await move_to(p,1350)
	Input.action_press("jump")
	Input.action_press("move_right")
	for i in 45:
		await frames(1)
		if p.position.x >= 1460:
			break
	Input.action_release("move_right")
	Input.action_release("jump")
	await frames(330)
	print("exit lift ",p.position)
	check(p.is_on_floor() and absf(p.position.y-160)<8,"ride to third floor")
	await move_to(p,1250)
	await tap("spell")
	await frames(50)
	check(room.stage == 6 and room.get_node("Gate").is_open,"upper seal opens exit")
	await capture("WanderingAnchor_Upper")
	await move_to(p,1080)
	check(room.is_solved,"room 8 exit solves")
	room.queue_free()
	await frames(3)
	room = load_room("res://rooms/falling_weight.tscn",path)
	await frames(10)
	check(not room.receiver_latched and not room.cargo_descended and room.get_node("HiddenWatch").collected,"room 7 replay resets mechanism and keeps watch")
	p = room.get_node("Player")
	cargo = room.get_node("Crate")
	await move_to(p,265)
	await tap("hand")
	await frames(50)
	await tap("hand")
	await frames(180)
	print("short throw ", cargo.position)
	check(room.cargo_descended and not room.receiver_latched,"short throw misses the lower receiver without locking the puzzle")
	await move_to(p,800)
	await frames(65)
	await move_to(p,cargo.position.x-55)
	await tap("hand")
	await frames(50)
	check(p.carried == cargo,"missed counterweight can be picked up downstairs")
	await move_to(p,220)
	Input.action_press("jump")
	Input.action_press("move_left")
	for i in 45:
		await frames(1)
		if p.position.x <= 100:
			break
	Input.action_release("move_left")
	Input.action_release("jump")
	await frames(330)
	print("return lift ", p.position)
	check(p.is_on_floor() and p.position.y < 400 and p.carried == cargo,"return lift recovers missed cargo to upper level")
	await move_to(p,560)
	await tap("hand")
	await frames(180)
	check(room.receiver_latched,"retry from upper floor solves receiver")
	room.queue_free()
	await frames(3)
	room = load_room("res://rooms/wandering_anchor.tscn",path)
	await frames(10)
	check(room.stage == 0 and not room.entry_powered and not room.get_node("ExitLift").powered and room.get_node("HiddenWatch").collected,"room 8 replay resets lifts and rail and keeps watch")
	# Inject a late puzzle state to exercise the real fade/recovery handler.
	p = room.get_node("Player")
	room.entry_powered = true
	room.stage = 5
	room.get_node("Ring").position = Vector2(1290,300)
	room.get_node("ExitLift").powered = true
	p.fade_and_respawn()
	await frames(60)
	check(room.stage == 0 and room.entry_powered and not room.get_node("ExitLift").powered and room.get_node("Ring").position == Vector2(1370,300),"late fall restores reachable anchor route")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("RESULT %d failures" % failures)
	await preload("res://tests/test_shutdown.gd").finish(self, failures)
