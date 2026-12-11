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
func walk(p: Player,x: float,settle: int = 12) -> void:
	var action := "move_right" if x>p.position.x else "move_left"
	Input.action_press(action)
	for i in 350:
		await frames(1)
		if p.position.x>=x if action=="move_right" else p.position.x<=x:
			break
	Input.action_release(action)
	await frames(settle)
func tap(action: String) -> void:
	Input.action_press(action)
	await frames(2)
	Input.action_release(action)
func _run() -> void:
	await _cog_contact_fixture()
	var previous := load("res://rooms/checkerboard_sacristy.tscn").instantiate() as Room
	check(previous.get_node("HUD").next_room=="res://rooms/second_hand.tscn","Level 3 links to Level 4")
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
	var socket := room.get_node("Socket") as PressurePlate
	var living := room.get_node("LivingPlate") as PressurePlate
	var art := room.get_node("EnvironmentArt")
	await frames(20)
	check(p.is_on_floor() and not gate.is_open and not hand.running,"safe grounded start; clock and gate locked")
	check(not socket.player_can_activate and living.player_can_activate and socket.position.distance_to(living.position)>180.0,"two separate native plates with distinct contact rules")
	check(art.cog.texture!=null and (art.cog.texture.get_size()*art.cog.scale).is_equal_approx(Vector2(48,48)) and gear.lock_rotation,"painted cog and physical body preserved")
	room._on_exit()
	check(not room.is_solved,"locked exit cannot be bypassed")
	await walk(p,400)
	check(not socket.pressed and not room.cargo_seated,"player cannot activate cargo socket")
	await walk(p,620)
	await frames(60)
	check(living.pressed and room.living_contact and not room.mechanism_latched and room.plate_charge==0.0,"player alone cannot charge clock")
	await walk(p,290)
	await walk(p,165)
	await walk(p,174)
	await tap("hand")
	await frames(45)
	check(p.carried==gear,"normal hand input picks up original gear")
	await walk(p,350)
	Input.action_press("hand")
	await frames(ceili(p.hold_to_drop*60.0)+60)
	Input.action_release("hand")
	await frames(55)
	check(p.carried==null and room.cargo_seated and socket.pressed and not gear.freeze,"real hold-to-place settles gear onto left plate")
	check(not room.mechanism_latched and not gate.is_open and not hand.running,"gear alone cannot power clock")
	await _capture("gear_only")
	await walk(p,620,2)
	check(living.pressed and room.plate_charge>0.0 and room.plate_charge<room.charge_seconds,"both contacts begin charging")
	Input.action_press("jump")
	await frames(5)
	Input.action_release("jump")
	check(not room.living_contact and room.plate_charge==0.0 and not room.mechanism_latched,"jump resets incomplete simultaneous charge")
	await frames(110)
	check(room.mechanism_latched and hand.running and gate.is_open,"landing and holding both plates powers clock")
	check(art._hub_lights[0].modulate.a>0.8 and art._hub_lights[1].modulate.a>0.8,"paired stored charge feedback visible")
	await _capture("dual_charge")
	await _capture("03_cog_latched")
	await walk(p,335)
	await walk(p,344)
	await tap("hand")
	await frames(50)
	check(p.carried==gear and not socket.pressed and not living.pressed,"cargo remains reusable after charge; both contacts released")
	check(room.mechanism_latched and gate.is_open and hand.running,"stored power survives leaving both plates")
	await walk(p,240)
	Input.action_press("hand")
	await frames(ceili(p.hold_to_drop*60.0)+60)
	Input.action_release("hand")
	await frames(55)
	check(p.carried==null and not room.cargo_seated,"gear can be parked away from sockets")
	await frames(500)
	check(hand.phase<0.001 and not hand._moving,"clock waits indefinitely without rider")
	room._on_exit()
	check(not room.is_solved,"powered exit still requires actual ride")
	await walk(p,620,10)
	Input.action_press("jump")
	Input.action_press("move_right")
	for i in 50:
		await frames(1)
		if p.position.x>=700:
			break
	Input.action_release("move_right")
	Input.action_release("jump")
	for i in 90:
		await frames(1)
		if p.is_on_floor():
			break
	check(p.is_on_floor() and absf(p.position.y-hand.position.y)<3 and absf(p.position.x-hand.position.x)<45,"actual jump boards physical hand")
	for i in 1000:
		await frames(1)
		if hand.phase>=0.999 and p.position.x>=1160:
			break
	check(room._rode_hand and p.position.x>=1160,"clock hand carries player through arc")
	await walk(p,1000,0)
	await frames(135)
	check(p.is_on_floor() and absf(p.position.x-p.spawn_point.x)<40 and not p._fading,"missed crossing recovers through the actual pit")
	check(room.mechanism_latched and gate.is_open and hand.phase>0.999,"fall retains stored charge and hand position")
	await walk(p,550)
	await tap("spell")
	await frames(330)
	check(hand.phase<0.001 and not hand._moving,"real moon spell recalls empty hand to near bank")
	await walk(p,620,10)
	Input.action_press("jump")
	Input.action_press("move_right")
	for i in 50:
		await frames(1)
		if p.position.x>=700:
			break
	Input.action_release("move_right")
	Input.action_release("jump")
	for i in 1000:
		await frames(1)
		if hand.phase>=0.999 and p.position.x>=1160:
			break
	check(p.position.x>=1160 and p.is_on_floor(),"repeat ride completes after recovery without recharging")
	await _capture("far_bank")
	Input.action_press("move_right")
	for i in 200:
		await frames(1)
		if room.is_solved:
			break
	Input.action_release("move_right")
	check(watch.collected and room.route_qualified,"existing secret watch collected; attempt qualified")
	check(room.is_solved and room.get_node("HUD")._transitioning and not room.get_node("HUD").reward.visible,"real exit completes room without reward prompt")
	room.queue_free()
	await frames(4)
	var replay := load("res://rooms/second_hand.tscn").instantiate() as Room
	replay.get_node("HiddenWatch").save_path = "user://second_hand_test_watch.cfg"
	add_child(replay)
	await frames(20)
	check(not replay.mechanism_latched and replay.plate_charge==0.0 and not replay.get_node("ClockHand").running and not replay.get_node("Gate").is_open,"new attempt resets both plate states and clock")
	check(replay.get_node("HiddenWatch").collected and not replay.route_qualified,"watch persists; replay qualification resets")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://second_hand_test_watch.cfg"))
	print("RESULT %d failures" % failures)
	await preload("res://tests/test_shutdown.gd").finish(self,failures)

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
	gear.global_position = Vector2(500,370)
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
