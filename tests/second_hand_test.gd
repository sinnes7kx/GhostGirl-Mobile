extends Node
## Second Hand, played with real input: put the hour right with the cog in the clockwork, take it
## out, and ride the long hand to midnight. Then what must not work, and the way over the gate.
var failures := 0
var room: Room
var p: Player
var gear: Crate
var hand: ClockHand
var gate: Gate

func _ready() -> void:
	_run.call_deferred()
func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1
		if is_instance_valid(p):
			print("     she ", p.position, " cog ", gear.position, " hands ", hand.minute, " ", hand.hour)
func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
func walk(x: float, settle: int = 12) -> void:
	var action := "move_right" if x > p.position.x else "move_left"
	Input.action_press(action)
	for i in 400:
		await frames(1)
		if (p.position.x >= x - 6.0) if action == "move_right" else (p.position.x <= x + 6.0):
			break
	Input.action_release(action)
	await frames(settle)
func tap(action: String) -> void:
	Input.action_press(action)
	await frames(2)
	Input.action_release(action)
func set_down() -> void:
	Input.action_press("hand")
	await frames(ceili(p.hold_to_drop * 60.0) + 40)
	Input.action_release("hand")
	await frames(40)
func hop(x: float, settle: int = 20) -> void:
	var action := "move_right" if x > p.position.x else "move_left"
	Input.action_press("jump")
	Input.action_press(action)
	for i in 90:
		await frames(1)
		if (p.position.x >= x - 10.0) if action == "move_right" else (p.position.x <= x + 10.0):
			break
	Input.action_release(action)
	await frames(8)
	Input.action_release("jump")
	for i in 90:
		await frames(1)
		if p.is_on_floor():
			break
	await frames(settle)
func face(action: String) -> void:
	Input.action_press(action)
	await frames(2)
	Input.action_release(action)
	await frames(8)
## One moonbeam, and the quarter it asks for.
func cast(wait := true) -> void:
	await tap("spell")
	if not wait:
		return
	for i in 90:
		await frames(1)
		if hand.turning:
			break
	for i in 200:
		await frames(1)
		if not hand.turning:
			break
	await frames(14)
func fresh(playing := false) -> void:
	room = load("res://rooms/second_hand.tscn").instantiate() as Room
	room.get_node("HiddenWatch").save_path = "user://second_hand_test_watch.cfg"
	room.get_node("HiddenPetal").save_path = "user://second_hand_test_watch.cfg"
	p = room.get_node("Player") as Player
	gear = room.get_node("Crate") as Crate
	hand = room.get_node("ClockHand") as ClockHand
	gate = room.get_node("Gate") as Gate
	if playing:
		get_tree().root.add_child(room)
		get_tree().current_scene = room
	else:
		add_child(room)
	await frames(24)
func done() -> void:
	if get_tree().current_scene == room:
		get_tree().current_scene = self
	room.queue_free()
	await frames(4)

func _run() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://second_hand_test_watch.cfg"))
	var only := OS.get_environment("GHOST_ONLY_CLOCK") != ""
	await _solve()
	if only:
		await _over_the_gate()
	else:
		_no_other_way()
		await _the_low_road()
		await _cog_on_deck()
		await _mistakes()
		await _over_the_gate()
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://second_hand_test_watch.cfg"))
	print("RESULT %d failures" % failures)
	await preload("res://tests/test_shutdown.gd").finish(self, failures)

func _solve() -> void:
	await fresh()
	check(p.is_on_floor() and hand.at_minute() == 3 and hand.at_hour() == 1 and not gate.is_open, "the clock stands at a quarter to three, the gate is shut")
	check(room.finishes_off_route(), "nothing has been solved yet")
	await walk(174)
	await tap("hand")
	await frames(45)
	check(p.carried == gear, "she takes the cog")
	await walk(560)
	await set_down()
	check(p.carried == null and gear.position.y > 560.0, "and leaves it under the gallery")
	await walk(690)
	await hop(700)
	check(hand.has_rider(), "a jump puts her on the deck of the long hand")
	await cast()
	check(hand.at_minute() == 0 and hand.at_hour() == 1 and hand.has_rider(), "moonlight carries her up to twelve; the hour hand stays behind")
	check(not room.mechanism_latched, "twelve on one hand alone is not midnight")
	await walk(915, 0)
	await hop(690)
	check(absf(p.position.y - 248.0) < 4.0, "from there she jumps to the gallery")
	await walk(640)
	await tap("hook")
	await frames(70)
	check(p.carried == gear, "the Rose Hook draws the cog up to her")
	await walk(640 if p.position.x < 600 else 660)
	await face("move_left")
	await set_down()
	check(room.cargo_seated, "the cog lies in the clockwork")
	await face("move_right")
	await cast()
	check(hand.at_minute() == 1 and hand.at_hour() == 0, "now one moonbeam moves both hands, against each other: the hour is right")
	await walk(gear.position.x + 52.0)
	await face("move_left")
	await tap("hand")
	await frames(45)
	check(p.carried == gear and not hand.is_coupled(), "she takes the cog out again")
	await walk(520)
	await set_down()
	await walk(660)
	await face("move_right")
	await cast()
	check(hand.at_minute() == 2 and hand.at_hour() == 0, "the long hand goes on alone")
	check(room.get_node("HiddenWatch").revealed, "and under the dial it points at something")
	await cast()
	await walk(462, 60)
	await walk(690)
	await hop(700)
	check(hand.has_rider() and hand.at_minute() == 3, "down on the deck once more")
	await cast()
	check(hand.midnight() and room.mechanism_latched and gate.is_open, "both hands at twelve: midnight, and the gate is free")
	check(hand.has_rider(), "she is there to hear it")
	await frames(60)
	await walk(1015, 0)
	await hop(1230, 30)
	check(p.position.x > 1160.0 and p.is_on_floor(), "from the top she jumps to the far bank")
	Input.action_press("move_right")
	for i in 200:
		await frames(1)
		if room.is_solved:
			break
	Input.action_release("move_right")
	check(room.is_solved and not room.off_route, "and out by the door, as the clock allows")
	if OS.get_environment("GHOST_ONLY_CLOCK") != "":
		await frames(30)
	await done()

## Every state the two hands and the cog can reach, without the cog ever leaving the floor.
func _no_other_way() -> void:
	var seen := {}
	var open := [Vector2i(3, 1)]
	while not open.is_empty():
		var s: Vector2i = open.pop_back()
		if seen.has(s):
			continue
		seen[s] = true
		open.append(Vector2i((s.x + 1) % 4, s.y))
	check(not seen.has(Vector2i(0, 0)) and seen.size() == 4, "with the cog on the floor it never strikes twelve")
	seen.clear()
	open = [Vector2i(0, 1)]       # the gallery is reached only from twelve
	while not open.is_empty():
		var s: Vector2i = open.pop_back()
		if seen.has(s):
			continue
		seen[s] = true
		open.append(Vector2i((s.x + 1) % 4, (s.y + 3) % 4))
	check(not seen.has(Vector2i(0, 0)) and seen.size() == 4, "nor with the cog put in and left there")

func _the_low_road() -> void:
	await fresh()
	hand.minute = 2
	await frames(4)
	var watch := room.get_node("HiddenWatch")
	p.position = Vector2(1200, 600)
	await frames(10)
	await walk(1172, 0)
	await hop(990, 20)
	check(hand.has_rider() and watch.collected and room.route_qualified, "the watch hangs where the hand points down, one brave jump below the bank")
	await cast()
	check(p.position.y < 604.0 and p.position.x < 800.0 and p.is_on_floor() and not p._fading, "and the hand brings her up again on the first bank")
	await done()

func _cog_on_deck() -> void:
	await fresh()
	hand.minute = 3
	gear.freeze = true
	gear.global_position = Vector2(672, 486)
	PhysicsServer2D.body_set_state(gear.get_rid(), PhysicsServer2D.BODY_STATE_TRANSFORM, Transform2D(0.0, gear.global_position))
	gear.freeze = false
	p.position = Vector2(730, 508)
	await frames(30)
	check(hand.has_rider() and gear.position.y < 500.0, "there is room for two on the deck")
	await cast()
	check(hand.has_rider() and absf(gear.position.y - 223.0) < 6.0, "the cog rides up beside her")
	await done()

func _mistakes() -> void:
	await fresh()
	# Up from the floor without the clock: neither she nor a thrown cog gets there.
	await walk(560)
	await hop(600)
	check(p.position.y > 590.0, "the gallery is too high to jump to")
	await walk(174)
	await tap("hand")
	await frames(45)
	await walk(440)
	Input.action_press("jump")
	await frames(20)
	await tap("hand")
	Input.action_release("jump")
	await frames(120)
	check(gear.position.y > 300.0 and not room.cargo_seated, "and too high to throw to")
	# Lost over the edge: the cog comes home, and she wakes at the start.
	PhysicsServer2D.body_set_state(gear.get_rid(), PhysicsServer2D.BODY_STATE_TRANSFORM, Transform2D(0.0, Vector2(960, 700)))
	gear.global_position = Vector2(960, 700)
	await frames(120)
	check(gear.global_position.distance_to(Vector2(225, 578)) < 30.0, "a lost cog comes back to where it lay")
	p.position = Vector2(900, 640)
	await frames(150)
	check(p.is_on_floor() and p.position.distance_to(p.spawn_point) < 60.0, "a fall costs nothing but the walk")
	# Stranded beyond the chasm with the hand elsewhere: the hub answers from there as well.
	p.position = Vector2(1300, 600)
	await frames(10)
	await face("move_left")
	await cast()
	check(hand.at_minute() == 0, "the clock can be called from the far bank")
	await cast(false)
	await frames(50)
	await cast(false)
	await frames(260)
	check(hand.at_minute() == 2 and not hand.turning, "an impatient second beam is remembered, not lost")
	p.position = Vector2(1570, 600)
	await frames(40)
	check(gate.is_open, "behind the gate she can always come back")
	await done()

func _over_the_gate() -> void:
	Cosmetics.save_path = "user://test_second_hand.json"
	Cosmetics.reset()
	await fresh(true)
	var ring := room.get_node("GateRing") as HookRing
	# The hand at twelve is the only place high enough to leap from.
	await walk(690)
	await hop(700)
	await cast()
	check(hand.has_rider() and hand.at_minute() == 0, "she takes the clock for a tower")
	Input.action_press("move_right")
	await frames(6)
	Input.action_press("jump")
	var threw := false
	var let_go := false
	for i in 320:
		await frames(1)
		if i == 14:
			Input.action_release("jump")
		if i > 12 and not threw and p.candidate == ring:
			await tap("hook")
			threw = true
		if threw and not let_go and p.hook_state == Player.Hook.SWINGING and p.global_position.x > ring.position.x + 132.0 and p.velocity.x > 0.0:
			await tap("jump")
			let_go = true
		if room.is_solved:
			break
	Input.action_release("move_right")
	check(threw and let_go and room.is_solved and room.off_route, "a swing on the high ring takes her over the shut gate")
	check(room.get_node("HiddenPetal")._taken, "past the petal")
	check(Cosmetics.owned.size() > 0, "and it is not forgotten: she finds something new")
	await frames(10)
	await done()
