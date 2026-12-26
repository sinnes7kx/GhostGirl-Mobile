extends Node
## The Long Chain, played with real input: ride the pan down, leave the crate on it in her place,
## find that the open gate has cost her the ring, lay a bight over the claw, take the crate off again.
var failures := 0
var room: Room
var p: Player
var crate: Crate
var gate: Gate
var pan: ScalePan
var ring: HookRing
const SAVE := "user://long_chain_test_watch.cfg"

func _ready() -> void:
	_run.call_deferred()
func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1
		if is_instance_valid(p):
			print("     she ", p.position, " crate ", crate.position, " paid ", room.paid, " bight ", room.bight, " candidate ", p.candidate)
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
func face(action: String) -> void:
	Input.action_press(action)
	await frames(2)
	Input.action_release(action)
	await frames(8)
func set_down() -> void:
	Input.action_press("hand")
	await frames(ceili(p.hold_to_drop * 60.0) + 40)
	Input.action_release("hand")
	await frames(30)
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
func climb() -> void:
	await walk(686)
	for y in [855, 750, 645]:
		await hop(686)
		check(absf(p.position.y - y) < 4.0, "  up to the step at %d" % y)
	await hop(600)
	check(absf(p.position.y - 560.0) < 4.0, "  and back on the gallery")
## Over the gap by the ring, to the far bank or home again.
func swing(way: int, landing: float) -> bool:
	var action := "move_right" if way > 0 else "move_left"
	Input.action_press(action)
	await frames(2)
	await tap("hook")
	var let_go := false
	for i in 400:
		await frames(1)
		if not let_go and p.hook_state == Player.Hook.SWINGING and p.hook_target == ring and (p.position.x - ring.position.x) * way > 90 and p.velocity.x * way > 0:
			await tap("jump")
			let_go = true
		if let_go and p.is_on_floor():
			break
	Input.action_release(action)
	await frames(14)
	return let_go and (p.position.x - landing) * way >= 0.0 and absf(p.position.y - 560.0) < 6.0
func fresh(playing := false) -> void:
	room = load("res://rooms/long_chain.tscn").instantiate() as Room
	room.get_node("HiddenWatch").save_path = SAVE
	room.get_node("HiddenPetal").save_path = SAVE
	p = room.get_node("Player") as Player
	crate = room.get_node("Crate") as Crate
	gate = room.get_node("Gate") as Gate
	pan = room.get_node("Pan") as ScalePan
	ring = room.get_node("Ring") as HookRing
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
func total() -> float:
	return room.paid["pan"] + room.paid["ring"] + room.paid["gate"] + room.bight

func _run() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	var previous := load("res://rooms/moon_lock.tscn").instantiate() as Room
	check(previous.get_node("HUD").next_room == "res://rooms/long_chain.tscn", "Level 5 links to Level 6")
	previous.free()
	var only := OS.get_environment("GHOST_ONLY_CHAIN") != ""
	await _solve()
	if not only:
		await _what_fails()
		await _first_over()
	await _over_the_gate()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	print("RESULT %d failures" % failures)
	await preload("res://tests/test_shutdown.gd").finish(self, failures)

## The crate goes onto the pan while she still holds it down herself.
func _weigh_the_pan() -> void:
	await walk(118, 150)
	check(pan.position.y > 958.0 and p.position.y > 955.0, "her weight takes the pan down")
	check(gate.is_open and room.paid["ring"] <= 0.0, "it lifts the gate, and the ring as well")
	await face("move_right")
	check(p.candidate == crate, "the crate is within reach from the pan")
	await tap("hook")
	await frames(70)
	if p.carried == null:
		await tap("hand")
		await frames(40)
	check(p.carried == crate, "she draws it to her")
	await walk(100)
	await face("move_right")
	await set_down()
	await walk(300, 40)
	check(pan.position.y > 958.0 and pan.bears_cargo(), "it stays on the pan in her place")

func _solve() -> void:
	await fresh()
	check(p.is_on_floor() and not gate.is_open and room.paid["ring"] == 180.0, "at first the ring hangs low and the gate is shut")
	await _weigh_the_pan()
	await walk(430)
	await face("move_left")
	check(p.candidate == room.get_node("ChainLink"), "from beyond the claw she can reach the link")
	await tap("hook")
	await frames(120)
	check(room.looped and room.bight == 220.0 and absf(pan.position.y - 740.0) < 1.0, "the bight lies over the claw, the pan hangs half way")
	check(p.hook_state == Player.Hook.IDLE and p.is_on_floor(), "she lets go of it again")
	check(p.candidate == crate, "now the crate is what she can reach")
	await tap("hook")
	await frames(130)
	check(room.paid["pan"] < 1.0 and room.paid["ring"] == 180.0 and gate.is_open, "without it the ring comes down, and the gate stays up")
	if p.carried != null:
		await set_down()
	await climb()
	check(await swing(1, 1000.0), "over the gap")
	Input.action_press("move_right")
	for i in 260:
		await frames(1)
		if room.is_solved:
			break
	Input.action_release("move_right")
	check(room.is_solved and not room.finishes_off_route(), "out through the open gate")
	check(absf(total() - 400.0) < 0.1, "not a link too many or too few")
	if OS.get_environment("GHOST_ONLY_CHAIN") != "":
		await frames(30)
	await done()

func _what_fails() -> void:
	await fresh()
	# Straight across: the gate is shut.
	check(await swing(1, 1000.0) if absf(p.position.x - 600.0) < 8.0 else await _walk_and_swing(), "she may cross at once")
	await walk(1200)
	check(not gate.is_open and p.position.x < 1225.0, "but there the gate is shut")
	await walk(1020)
	check(await swing(-1, 640.0), "and she can come back")
	# The obvious plan: gate open, ring gone.
	await _weigh_the_pan()
	await climb()
	await walk(625)
	check(gate.is_open and not ring.is_in_group("hook_target"), "gate open, ring in the bell")
	Input.action_press("move_right")
	Input.action_press("jump")
	await frames(80)
	Input.action_release("jump")
	Input.action_release("move_right")
	await frames(30)
	check(p.position.y > 950.0 and p.position.x < 1000.0, "a jump alone is too short; she lands below unharmed")
	# The bight, then her own weight: half way down is a cave.
	await walk(430)
	await face("move_left")
	await tap("hook")
	await frames(120)
	await tap("hook")
	await frames(130)
	if p.carried != null:
		await set_down()
	await climb()
	await walk(118, 120)
	check(absf(p.position.y - 740.0) < 4.0, "with the bight taken the pan stops half way")
	await walk(365)
	check(room.get_node("HiddenWatch").collected and room.route_qualified, "beside the hidden watch")
	await walk(430, 60)
	await walk(330)
	check(p.candidate == room.get_node("ChainLink"), "under the claw she can lift the bight off again")
	await tap("hook")
	await frames(150)
	check(not room.looped and not gate.is_open and room.bight == 0.0 and absf(total() - 400.0) < 0.1, "and everything is as before")
	check(p.hook_state == Player.Hook.IDLE, "she is free")
	await done()
func _walk_and_swing() -> bool:
	await walk(615)
	return await swing(1, 1000.0)

## Another honest way: be on the ring before the chain runs out. While she hangs there it cannot rise.
func _first_over() -> void:
	await fresh()
	await walk(480, 10)
	if p.position.y < 600.0:
		p.position = Vector2(480, 958)
		await frames(20)
	await tap("hand")
	await frames(45)
	check(p.carried == crate, "she takes the crate along")
	await climb()
	await walk(590)
	await face("move_left")
	await tap("hand")
	await frames(14)
	Input.action_press("move_right")
	for i in 200:
		await frames(1)
		if p.position.x > 600.0 and p.candidate == ring:
			break
	Input.action_release("move_right")
	var over := await swing(1, 1000.0)
	print("INFO throw and run: over ", over, " gate ", gate.is_open, " crate ", crate.position)
	check(over and gate.is_open, "thrown onto the pan from afar, the crate opens the gate while she swings")
	await done()

func _over_the_gate() -> void:
	Cosmetics.save_path = "user://test_long_chain.json"
	Cosmetics.reset()
	await fresh(true)
	var high := room.get_node("WheelRing") as HookRing
	await walk(630, 0)
	Input.action_press("move_right")
	Input.action_press("jump")
	await frames(14)
	Input.action_release("jump")
	await tap("hook")
	var stage := 0
	var nearest := 9999.0
	for i in 500:
		await frames(1)
		if stage == 0 and p.hook_state == Player.Hook.SWINGING and p.position.x > ring.position.x + 130.0 and p.velocity.x > 0.0:
			await tap("jump")
			stage = 1
		if stage == 1:
			nearest = minf(nearest, p.hand_position().distance_to(high.position))
		if stage == 1 and p.candidate == high and p.hook_state == Player.Hook.IDLE:
			await tap("hook")
			stage = 2
		elif stage == 2 and p.hook_state == Player.Hook.SWINGING and p.position.x > high.position.x + 110.0 and p.velocity.x > 0.0:
			await tap("jump")
			stage = 3
		if room.is_solved:
			break
	Input.action_release("move_right")
	check(stage >= 2 and room.is_solved and room.off_route, "from one swing into the next, over the shut gate (stage %d, %d away)" % [stage, nearest])
	check(room.get_node("HiddenPetal")._taken, "past the petal")
	check(Cosmetics.owned.size() > 0, "and she finds something new for it")
	await frames(10)
	await done()
