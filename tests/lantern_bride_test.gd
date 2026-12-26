extends Node
## Both rooms solved from the spawn with real input only, then the clever way out of the second.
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
	# Set GHOST_ONLY_BRIDE=1 to film the second room alone with --write-movie.
	if OS.get_environment("GHOST_ONLY_BRIDE").is_empty():
		await weighed_door()
	await lantern_bride()
	print("RESULT %d failures" % failures)
	await preload("res://tests/test_shutdown.gd").finish(self, failures)

func weighed_door() -> void:
	var first := load("res://rooms/weighed_door.tscn").instantiate() as Room
	add_child(first)
	await frames(12)
	check(first.get_node("HallPainting").texture != null, "Level 1 painting imported")
	var hud := first.get_node("HUD")
	check(hud.next_room == "res://rooms/lantern_bride.tscn", "Level 1 links to Lantern Bride")
	var first_player := first.get_node("Player") as Player
	var first_crate := first.get_node("Crate") as Crate
	check(first_player.is_on_floor() and absf(first_player.position.x-120.0)<1.0,"Level 1 starts at actual spawn")
	check(first.get_node("Crate/PaintedCrate") is Sprite2D and first.get_node("Gate/Bars") is Sprite2D,"Level 1 has editable painted puzzle sprites")
	var painted_bars := first.get_node("Gate/Bars") as Sprite2D
	check(is_equal_approx(painted_bars.scale.x,painted_bars.scale.y),"gate art retains original proportions")
	Input.action_press("move_right")
	for i in 70:
		if first_player.position.x>=215.0:
			break
		await frames(1)
	Input.action_release("move_right")
	await frames(12)
	check(first_player.candidate == first_crate, "Level 1 crate target is reachable")
	Input.action_press("hook")
	await frames(1)
	Input.action_release("hook")
	await frames(65)
	check(first_player.carried == first_crate, "Level 1 hook pulls crate")
	Input.action_press("move_right")
	for i in 200:
		if first_player.global_position.x >= 735.0:
			break
		await frames(1)
	Input.action_release("move_right")
	await frames(30)
	Input.action_press("hand")
	await frames(2)
	Input.action_release("hand")
	await frames(150)
	check(first.get_node("Gate").is_open, "Level 1 crate still opens gate")
	var bank_spot := first_player.global_position
	first_player.global_position = first.get_node("Gate").global_position+Vector2(-60,-1)
	await frames(60)
	check(not painted_bars.visible and first.get_node("Plate/ContactLight").self_modulate.a>0.1,"actual plate contact animates textured gate and receiver light")
	first_player.global_position = bank_spot
	first_player.velocity = Vector2.ZERO
	await frames(20)
	await frames(5)
	Input.action_press("hook")
	await frames(1)
	Input.action_release("hook")
	Input.action_press("move_right")
	var first_released := false
	for i in 400:
		await frames(1)
		if not first_released and first_player.hook_state == Player.Hook.SWINGING and first_player.global_position.x > 960.0 and first_player.velocity.x > 0.0:
			Input.action_press("jump")
			await frames(1)
			Input.action_release("jump")
			first_released = true
		if first.is_solved:
			break
	Input.action_release("move_right")
	check(first_released and first.is_solved, "Level 1 real swing and exit still solve")
	check(hud._transitioning and not hud.reward.visible and not hud.touch.visible, "completion uses automatic progression rather than reward roll")
	first.queue_free()
	await frames(2)

func go(p: Player, x: float) -> void:
	var side := "move_right" if x > p.position.x else "move_left"
	var way := signf(x - p.position.x)
	Input.action_press(side)
	for i in 400:
		await frames(1)
		if (x - p.position.x) * way <= 6.0:
			break
	Input.action_release(side)
	await frames(14)

func face(p: Player, way: int) -> void:
	if p.facing != way:
		Input.action_press("move_right" if way > 0 else "move_left")
		await frames(2)
		Input.action_release("move_right" if way > 0 else "move_left")
	await frames(8)

func tap(action: String, held: int = 2) -> void:
	Input.action_press(action)
	await frames(held)
	Input.action_release(action)

## A held jump towards x, steering until she is above it.
func hop(p: Player, x: float) -> void:
	var side := "move_right" if x > p.position.x else "move_left"
	var way := signf(x - p.position.x)
	Input.action_press("jump")
	Input.action_press(side)
	for i in 70:
		await frames(1)
		if (x - p.position.x) * way <= 14.0:
			Input.action_release(side)
		if i > 6 and p.is_on_floor():
			break
	Input.action_release(side)
	Input.action_release("jump")
	await frames(16)

func swing_over(p: Player, let_go_x: float, until: Callable) -> bool:
	await tap("hook", 1)
	Input.action_press("move_right")
	var released := false
	for i in 400:
		await frames(1)
		if not released and p.hook_state == Player.Hook.SWINGING and p.position.x > let_go_x and p.velocity.x > 0.0:
			await tap("jump", 1)
			released = true
		if until.call():
			break
	Input.action_release("move_right")
	await frames(20)
	return released

func bride() -> Room:
	var room := load("res://rooms/lantern_bride.tscn").instantiate() as Room
	room.get_node("HiddenWatch").save_path = "user://lantern_test_watch.cfg"
	room.get_node("HiddenPetal").save_path = "user://lantern_test_watch.cfg"
	add_child(room)
	return room

func lantern_bride() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://lantern_test_watch.cfg"))
	var room := bride()
	var p := room.get_node("Player") as Player
	var lantern := room.get_node("Crate") as Crate
	var gate := room.get_node("Gate") as Gate
	var ring := room.get_node("Ring") as LanternRing
	var near := room.get_node("NearLace") as LaceBlock
	var chasm := room.get_node("ChasmLace") as LaceBlock
	var high := room.get_node("HighCandles") as CandleSconce
	var low := room.get_node("LowCandles") as CandleSconce
	await frames(40)
	check(p.is_on_floor() and near.lit and not chasm.lit and not ring.lit and not gate.is_open, "only the lace beside the lantern is real")
	await go(p, 685.0)
	await tap("hand")
	await frames(40)
	check(p.carried == lantern, "she takes the lantern in both hands")
	await go(p, 1066.0)
	check(not ring.lit, "carried to the very edge, the light does not reach the ring")
	await go(p, 890.0)
	await hop(p, 985.0)
	check(p.is_on_floor() and absf(p.position.y - 520.0) < 3.0, "lit lace carries her")
	await go(p, 988.0)
	await face(p, 1)
	await tap("hand")
	await frames(130)
	print("lantern ", lantern.position, " player ", p.position)
	check(chasm.lit and absf(lantern.position.y - 318.0) < 4.0, "thrown into the dark, the light lands on lace it woke itself")
	check(not near.lit and absf(p.position.y - 620.0) < 3.0, "and the lace she stood on is gone")
	check(ring.lit, "the ring above the chasm is real")
	await go(p, 1066.0)
	await face(p, 1)
	check(p.candidate == ring, "with empty hands she can reach it")
	check(await swing_over(p, 1305.0, func() -> bool: return p.is_on_floor() and p.position.x > 1416.0), "she swings across")
	check(p.position.x > 1416.0 and p.is_on_floor() and not gate.is_open, "the far side is dark and shut")
	await go(p, 1436.0)
	await face(p, -1)
	check(p.candidate == lantern, "from here the Rose Hook reaches back to the light")
	await tap("hook", 1)
	await frames(70)
	check(p.carried == lantern and not ring.lit, "the light comes over and the way back is a memory")
	await go(p, 1556.0)
	check(not gate.is_open and not (high.lit and low.lit), "no place on the floor lights both candles")
	await go(p, 1756.0)
	await hop(p, 1661.0)
	check(absf(p.position.y - 545.0) < 3.0 and low.lit and not high.lit, "the low lace lights one candle only")
	await hop(p, 1526.0)
	print("high lace ", p.position)
	check(absf(p.position.y - 465.0) < 3.0 and low.lit and high.lit, "between them one light reaches both")
	await tap("hand", 30)
	await frames(40)
	print("set down ", lantern.position)
	check(p.carried == null and absf(lantern.position.y - 443.0) < 4.0 and gate.is_open, "left there, it holds its own floor and the doorway open")
	Input.action_press("move_right")
	for i in 200:
		await frames(1)
		if room.is_solved:
			break
	Input.action_release("move_right")
	check(room.is_solved and not room.off_route, "Lantern Bride solved through its open gate")
	check(room.get_node("HUD")._transitioning, "and the next room follows")
	await frames(30)
	room.queue_free()
	await frames(4)
	if not OS.get_environment("GHOST_ONLY_BRIDE").is_empty():
		return
	# The clever way: once across, the high ring carries her over the shut gate.
	room = bride()
	p = room.get_node("Player") as Player
	gate = room.get_node("Gate") as Gate
	var high_ring := room.get_node("GateRing") as HookRing
	p.global_position = Vector2(1739, 619)
	await frames(12)
	Input.action_press("move_right")
	await frames(6)
	Input.action_press("jump")
	var threw := false
	var let_go := false
	for i in 300:
		await frames(1)
		if i == 14:
			Input.action_release("jump")
		if i > 12 and not threw and p.candidate == high_ring:
			await tap("hook", 1)
			threw = true
		if threw and not let_go and p.hook_state == Player.Hook.SWINGING and p.global_position.x > high_ring.position.x + 125.0 and p.velocity.x > 0.0:
			await tap("jump", 1)
			let_go = true
		if room.is_solved:
			break
	Input.action_release("move_right")
	check(threw and let_go and room.is_solved and room.off_route, "the high ring goes over the closed gate, and the room knows")
	check(room.get_node("HiddenPetal").collected, "the petal hangs on that arc")
	room.queue_free()
	await frames(4)
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://lantern_test_watch.cfg"))
