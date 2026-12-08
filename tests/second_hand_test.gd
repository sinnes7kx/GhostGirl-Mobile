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
func _run() -> void:
	await _cog_contact_fixture()
	var previous := load("res://rooms/checkerboard_sacristy.tscn").instantiate() as Room
	check(previous.get_node("HUD").next_room == "res://rooms/second_hand.tscn", "Level 3 links to Level 4")
	previous.free()
	var room := load("res://rooms/second_hand.tscn").instantiate() as Room
	var watch := room.get_node("HiddenWatch")
	watch.save_path = "user://second_hand_test_watch.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(watch.save_path))
	add_child(room)
	var p := room.get_node("Player") as Player
	var gear := room.get_node("Crate") as Crate
	var hand := room.get_node("ClockHand") as ClockHand
	var gate := room.get_node("Gate") as Gate
	await frames(12)
	check(p.is_on_floor() and not gate.is_open and not hand.running, "initial grounded player and stopped clock")
	check(gear.is_in_group("carryable") and gear.is_in_group("hook_target"), "gear is reusable light object")
	var art := room.get_node("EnvironmentArt")
	check(art.cog.texture!=null and (art.cog.texture.get_size()*art.cog.scale).is_equal_approx(Vector2(48,48)) and gear.lock_rotation,"high-resolution cog art independent of locked body")
	room._on_exit()
	check(not room.is_solved, "cannot bypass clock")
	# Set the gear directly on the socket, verify it does not count as a throw.
	gear.global_position = Vector2(680,578)
	PhysicsServer2D.body_set_state(gear.get_rid(), PhysicsServer2D.BODY_STATE_TRANSFORM, Transform2D(0.0,gear.global_position))
	await frames(30)
	check(not room.mechanism_latched, "placement without throw does not power clock")
	gear.respawn()
	await frames(40)
	# Normal inputs pick up the gear near its home, then back up to throw range.
	Input.action_press("move_right")
	for i in 45:
		await frames(1)
		if p.position.x >= 165:
			break
	Input.action_release("move_right")
	await frames(12)
	Input.action_press("hand")
	await frames(2)
	Input.action_release("hand")
	await frames(40)
	check(p.carried == gear, "real hand input picks up gear")
	Input.action_press("move_left")
	for i in 45:
		await frames(1)
		if p.position.x <= 99:
			break
	Input.action_release("move_left")
	await frames(12)
	Input.action_press("move_right")
	await frames(1)
	Input.action_release("move_right")
	await frames(12)
	print("throw from ",p.position," origin ",p.throw_origin())
	Input.action_press("hand")
	await frames(2)
	Input.action_release("hand")
	for i in 160:
		await frames(1)
		if room.mechanism_latched:
			break
	print("gear ",gear.position," vel ",gear.linear_velocity," thrown ",room.gear_was_thrown)
	check(p.carried == null and room.gear_was_thrown, "real throw released gear")
	check(room.mechanism_latched and gate.is_open and hand.running, "thrown gear powers clock and unlocks door")
	check(not gear.is_in_group("carryable") and gear.freeze, "latched gear fixed in socket")
	await _capture("03_cog_latched")
	await frames(900)
	check(hand.phase < 0.001, "clock hand waits indefinitely without a rider")
	# Walk to the platform's left edge, then jump on its deck.
	Input.action_press("move_right")
	for i in 200:
		await frames(1)
		if p.position.x >= 620:
			break
	Input.action_release("move_right")
	await frames(10)
	print("near bank ",p.position," hand ",hand.position," phase ",hand.phase)
	for i in 1300:
		if hand.phase < 0.001:
			break
		await frames(1)
	Input.action_press("jump")
	Input.action_press("move_right")
	for i in 50:
		await frames(1)
		if p.position.x >= 700:
			break
	Input.action_release("move_right")
	Input.action_release("jump")
	for i in 90:
		await frames(1)
		if p.is_on_floor():
			break
	print("board ",p.position," hand ",hand.position," phase ",hand.phase)
	check(p.is_on_floor() and absf(p.position.y-hand.position.y)<3 and absf(p.position.x-hand.position.x)<45, "player boards actual physics platform")
	var max_x := p.position.x
	for i in 1000:
		await frames(1)
		max_x = maxf(max_x,p.position.x)
		if hand.phase >= 0.999 and p.position.x >= 1160:
			break
	print("ride max ",max_x," current ",p.position," hand ",hand.position," rode ",room._rode_hand)
	check(room._rode_hand and p.position.x >= 1160, "physics platform transports player across gap")
	Input.action_press("move_right")
	for i in 200:
		await frames(1)
		if room.is_solved:
			break
	Input.action_release("move_right")
	check(watch.collected, "pocket watch collected on far shore")
	check(room.is_solved and room.get_node("HUD")._transitioning and not room.get_node("HUD").reward.visible, "automatic progression without a prompt")
	room.queue_free()
	await frames(2)
	var replay := load("res://rooms/second_hand.tscn").instantiate() as Room
	replay.get_node("HiddenWatch").save_path = "user://second_hand_test_watch.cfg"
	add_child(replay)
	await frames(12)
	check(not replay.mechanism_latched and not replay.get_node("ClockHand").running and not replay.get_node("Gate").is_open, "replay resets clock")
	check(replay.get_node("HiddenWatch").collected, "watch persists on replay")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://second_hand_test_watch.cfg"))
	print("RESULT %d failures" % failures)
	await preload("res://tests/test_shutdown.gd").finish(self, failures)

# A previously thrown cog can pass through zero velocity before contacting
# anything. This controlled physics fixture is separate from the real solution.
func _cog_contact_fixture() -> void:
	var room := load("res://rooms/second_hand.tscn").instantiate() as Room
	add_child(room)
	var gear := room.get_node("Crate") as Crate
	var bank := room.get_node("Player/GameplayFeedback") as GameplayFeedback
	await frames(30)
	var original_mass := gear.mass
	var original_shape := (gear.get_node("CollisionShape2D") as CollisionShape2D).shape as RectangleShape2D
	# Launch vertically, away from the receiver and player, to isolate the apex.
	gear.global_position = Vector2(400,370)
	PhysicsServer2D.body_set_state(gear.get_rid(),PhysicsServer2D.BODY_STATE_TRANSFORM,Transform2D(0.0,gear.global_position))
	gear.linear_velocity = Vector2(0,-300)
	gear.sleeping = false
	room.gear_was_thrown = true
	var before := bank._serial
	await frames(32)
	check(gear.position.y<500 and bank._serial==before,"no landing cue at airborne cog apex")
	await _capture("01_cog_airborne")
	var captured := false
	for i in 65:
		await frames(1)
		if not captured and bank._serial==before+1:
			captured = true
			await _capture("02_cog_contact")
	check(gear.position.y>560 and bank._serial==before+1,"one landing cue after real cog contact")
	check(gear.mass==original_mass and original_shape.size==Vector2(44,44) and gear.lock_rotation,"cog mass, collision and body rotation preserved")
	await frames(30)
	check(bank._serial==before+1,"resting cog does not repeat landing cue")
	room.queue_free()
	await frames(2)

func _capture(label: String) -> void:
	var folder := OS.get_environment("GHOST_GIRL_M03_CAPTURE_DIR")
	if folder.is_empty():
		return
	DirAccess.make_dir_recursive_absolute(folder)
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	check(image!=null and not image.is_empty() and image.save_png(folder.path_join(label+".png"))==OK,"capture "+label)
