extends Node
## Moon-lock, played with real input: fill the second basin, shut the water in, empty the first,
## walk over its bed, and take the weight that floated up. Then every short cut that must fail.
var failures := 0
var room: Room
var p: Player
var crate: Crate
var gate: Gate
var outer: TideBasin
var inner: TideBasin

func _ready() -> void:
	_run.call_deferred()
func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1
		if is_instance_valid(p):
			print("     she ", p.position, " crate ", crate.position, " water ", outer.level, " ", inner.level, " candidate ", p.candidate)
func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
func walk(x: float, settle: int = 12) -> void:
	var action := "move_right" if x > p.position.x else "move_left"
	Input.action_press(action)
	for i in 420:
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
func hop(x: float, settle: int = 16) -> void:
	var action := "move_right" if x > p.position.x else "move_left"
	Input.action_press("jump")
	if absf(x - p.position.x) > 12.0:
		Input.action_press(action)
	for i in 100:
		await frames(1)
		if (p.position.x >= x - 10.0) if action == "move_right" else (p.position.x <= x + 10.0):
			Input.action_release(action)
		if i > 16:
			Input.action_release("jump")
		if i > 6 and p.is_on_floor():
			break
	Input.action_release(action)
	Input.action_release("jump")
	await frames(settle)
func face(action: String) -> void:
	Input.action_press(action)
	await frames(2)
	Input.action_release(action)
	await frames(8)
## Moonlight into the gem, and wait for the water.
func tide(wait := 300) -> void:
	var before: bool = room.tide_high
	await tap("spell")
	for i in 90:
		await frames(1)
		if room.tide_high != before:
			break
	await frames(wait)
func climb() -> void:
	await walk(1046)
	for y in [860, 750, 640, 530]:
		await hop(1050)
		check(absf(p.position.y - y) < 4.0, "  up to the ledge at %d" % y)
	await hop(1150)
func fresh(playing := false) -> void:
	room = load("res://rooms/moon_lock.tscn").instantiate() as Room
	room.get_node("HiddenWatch").save_path = "user://moon_lock_test_watch.cfg"
	room.get_node("HiddenPetal").save_path = "user://moon_lock_test_watch.cfg"
	p = room.get_node("Player") as Player
	crate = room.get_node("Crate") as Crate
	gate = room.get_node("Gate") as Gate
	outer = room.get_node("OuterBasin") as TideBasin
	inner = room.get_node("InnerBasin") as TideBasin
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
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://moon_lock_test_watch.cfg"))
	var previous := load("res://rooms/second_hand.tscn").instantiate() as Room
	check(previous.get_node("HUD").next_room == "res://rooms/moon_lock.tscn", "Level 4 links to Level 5")
	previous.free()
	var only := OS.get_environment("GHOST_ONLY_LOCK") != ""
	await _solve()
	if not only:
		await _short_cuts()
		await _the_dry_side()
	await _over_the_gate()
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://moon_lock_test_watch.cfg"))
	print("RESULT %d failures" % failures)
	await preload("res://tests/test_shutdown.gd").finish(self, failures)

func _solve() -> void:
	await fresh()
	check(p.is_on_floor() and outer.level > 950.0 and inner.level > 950.0 and not gate.is_open, "both basins lie empty under a new moon")
	await face("move_left")
	await tide(230)
	check(outer.level < 632.0 and inner.level > 950.0, "the moon fills, the first basin fills with it; the second stays dry")
	await walk(160)
	await frames(170)
	check(room.get_node("Sluice").powered and inner.level < 632.0, "her weight on the plate draws the sluice, and the water passes")
	check(crate.position.y < 660.0, "the crate has come up with it")
	await walk(300)
	await frames(30)
	check(not room.get_node("Sluice").powered, "she steps off, the sluice falls")
	await face("move_left")
	await tide(240)
	check(outer.level > 958.0 and inner.level < 632.0, "the tide goes out, and only the first basin follows")
	await walk(470, 40)
	await walk(700)
	check(p.is_on_floor() and p.position.y > 960.0 and not p._fading, "its bed is a road now")
	await climb()
	check(absf(p.position.y - 470.0) < 4.0, "and the ledges a stair to the top of the lock")
	await walk(1190, 0)
	await hop(1400)
	check(absf(p.position.y - 620.0) < 6.0, "the far raft floats high enough to step on")
	await walk(1500)
	await tap("hook")
	await frames(60)
	if p.carried == null:
		await tap("hand")
		await frames(45)
	check(p.carried == crate, "from there she takes the crate out of the water")
	await walk(1500, 0)
	await hop(1690)
	check(p.position.x > 1640.0 and absf(p.position.y - 560.0) < 4.0, "and carries it over to the gallery")
	await walk(1716)
	await set_down()
	check(room.get_node("GatePlate").pressed and gate.is_open, "its weight frees the gate")
	Input.action_press("jump")
	Input.action_press("move_right")
	await frames(20)
	Input.action_release("jump")
	for i in 260:
		await frames(1)
		if room.is_solved:
			break
	Input.action_release("move_right")
	check(room.is_solved and not room.off_route, "out by the gate")
	if OS.get_environment("GHOST_ONLY_LOCK") != "":
		await frames(30)
	await done()

func _short_cuts() -> void:
	await fresh()
	# With the tide in, there is no way from the first bank to the lock.
	await face("move_left")
	await tide(250)
	await walk(508)
	check(room.get_node("Raft").has_rider(), "the raft lies level with the bank")
	await walk(560, 0)
	Input.action_press("move_right")
	Input.action_press("jump")
	await frames(60)
	Input.action_release("jump")
	Input.action_release("move_right")
	await frames(110)
	check(p.is_on_floor() and p.position.distance_to(p.spawn_point) < 60.0, "from it she jumps short, and wakes at the start")
	# Nothing beyond the raft can call the moon.
	var gem: Vector2 = room.get_node("MoonGem").position
	check(gem.distance_to(Vector2(985, 464)) > p.spell_range + p.spell_hit_radius + 60.0, "no ledge is within reach of the gem")
	# The raft carries her up from the bed.
	await face("move_left")
	await tide(240)
	p.position = Vector2(508, 940)
	await frames(20)
	await tide(240)
	check(room.get_node("Raft").has_rider() and p.position.y < 625.0, "on the raft moonlight works at once, and she rides the tide")
	# Taken by the water while standing on the bed.
	await tide(240)
	p.position = Vector2(760, 968)
	await frames(10)
	room.turn_tide()
	await frames(200)
	check(p.position.distance_to(p.spawn_point) < 60.0, "caught on the bed by the tide she only has to begin again")
	await done()

func _the_dry_side() -> void:
	await fresh()
	# Over the lock while the second basin is dry: she can always climb out, never across.
	p.position = Vector2(1380, 968)
	await frames(12)
	await walk(1252)
	for y in [860, 750, 640, 530]:
		await hop(1248)
	await hop(1150)
	check(absf(p.position.y - 470.0) < 4.0, "from the dry second basin the ledges lead back up")
	await walk(1190, 0)
	Input.action_press("move_right")
	Input.action_press("jump")
	await frames(70)
	Input.action_release("jump")
	Input.action_release("move_right")
	await frames(40)
	check(p.position.x < 1640.0 and p.position.y > 900.0, "a jump alone does not reach the gallery")
	# The watch in the cave below the first bank.
	p.position = Vector2(480, 968)
	await frames(10)
	await walk(90)
	check(room.get_node("HiddenWatch").collected and room.route_qualified, "the watch lies in the cave that the tide hides")
	# Weight on the first plate keeps the sluice open: then the second basin empties again.
	inner.level = 628.0
	crate.freeze = true
	crate.global_position = Vector2(160, 596)
	PhysicsServer2D.body_set_state(crate.get_rid(), PhysicsServer2D.BODY_STATE_TRANSFORM, Transform2D(0.0, crate.global_position))
	crate.freeze = false
	await frames(230)
	check(room.get_node("Sluice").powered and inner.level > 955.0, "an open sluice holds nothing back")
	check(room.get_node("FarRaft").position.y > 940.0, "and the far raft sinks with it")
	await done()

func _over_the_gate() -> void:
	Cosmetics.save_path = "user://test_moon_lock.json"
	Cosmetics.reset()
	await fresh(true)
	var leap := room.get_node("LeapRing") as HookRing
	var ring := room.get_node("GateRing") as HookRing
	await walk(480, 30)
	await climb()
	await walk(1140, 4)
	check(p.candidate != leap, "from the lock the far ring is just out of reach")
	Input.action_press("move_right")
	await frames(5)
	Input.action_press("jump")
	var stage := 0
	for i in 420:
		await frames(1)
		if i == 14:
			Input.action_release("jump")
		if stage == 0 and p.candidate == leap:
			await tap("hook")
			stage = 1
		elif stage == 1 and p.hook_state == Player.Hook.SWINGING and p.position.x > leap.position.x + 120.0 and p.velocity.x > 0.0:
			await tap("jump")
			stage = 2
		elif stage == 2 and p.is_on_floor():
			break
	Input.action_release("move_right")
	Input.action_release("jump")
	check(stage == 2 and p.position.x > 1640.0 and p.is_on_floor(), "but in a leap she catches it, and swings over dry stone")
	await walk(1662, 20)
	Input.action_press("move_right")
	await frames(3)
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
		if threw and not let_go and p.hook_state == Player.Hook.SWINGING and p.position.x > ring.position.x + 125.0 and p.velocity.x > 0.0:
			await tap("jump")
			let_go = true
		if room.is_solved:
			break
	Input.action_release("move_right")
	check(let_go and room.is_solved and room.off_route, "a second swing takes her over the shut gate")
	check(room.get_node("HiddenPetal")._taken, "past the petal")
	check(Cosmetics.owned.size() > 0, "and she finds something new for it")
	await frames(10)
	await done()
