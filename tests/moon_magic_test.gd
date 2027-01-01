extends Node
## Plays the rooms made of her newer spells with real input, then checks mistakes and recovery.
## `-- --part=loft|loft_errors|hour|kit` runs one part. With a window, `--shots=<folder>` saves pictures.
const LOFT := "res://rooms/lamplighters_loft.tscn"
const HOUR := "res://rooms/prototypes/stilled_hour.tscn"
const OPS := preload("res://kit/kit_ops.gd")
var failures := 0
var shots := ""
var part := ""
var room: KitChamber
var p: Player

func _ready() -> void:
	for word in OS.get_cmdline_user_args():
		if word.begins_with("--shots="):
			shots = word.trim_prefix("--shots=")
		if word.begins_with("--part="):
			part = word.trim_prefix("--part=")
	_run.call_deferred()

func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label + ("" if ok or not is_instance_valid(p) else "   [she is at %s]" % p.position))
	if not ok:
		failures += 1

func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func until(done: Callable, limit := 600) -> bool:
	for i in limit:
		if done.call():
			return true
		await frames(1)
	return done.call()

func shot(title: String) -> void:
	if shots.is_empty() or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(shots.path_join(title + ".png"))

func tap(action: String, held := 2) -> void:
	Input.action_press(action)
	await frames(held)
	Input.action_release(action)

func walk_to(x: float, limit := 700) -> void:
	var right := x > p.position.x
	var action := "move_right" if right else "move_left"
	Input.action_press(action)
	await until(func() -> bool: return (p.position.x >= x) if right else (p.position.x <= x), limit)
	Input.action_release(action)
	await frames(15)

## Jump, steer to x, and wait to land.
func hop(x: float) -> void:
	var right := x > p.position.x
	var action := "move_right" if right else "move_left"
	Input.action_press(action)
	Input.action_press("jump")
	await frames(3)
	await until(func() -> bool: return (p.position.x >= x) if right else (p.position.x <= x), 70)
	Input.action_release(action)
	await until(func() -> bool: return p.is_on_floor(), 120)
	Input.action_release("jump")
	await frames(10)

func cast(way: int, wait := 75) -> void:
	p.facing = way
	await tap("spell")
	await frames(wait)

func open(path: String) -> void:
	room = (load(path) as PackedScene).instantiate() as KitChamber
	add_child(room)
	p = room.get_node("Player") as Player
	await frames(30)

func shut() -> void:
	room.queue_free()
	await frames(3)

func stand(at: Vector2) -> void:
	p.global_position = at
	p.velocity = Vector2.ZERO
	p.reset_physics_interpolation()
	await frames(20)

func _run() -> void:
	var parts := {"loft": _loft, "loft_errors": _loft_errors, "hour": _hour, "kit": _kit}
	for key: String in parts:
		if part.is_empty() or part == key:
			await (parts[key] as Callable).call()
	print("RESULT %d failures" % failures)
	await preload("res://tests/test_shutdown.gd").finish(self, failures)

func _loft() -> void:
	await open(LOFT)
	var low := room.get_node("FootholdLow") as CrystalFoothold
	var high := room.get_node("FootholdHigh") as CrystalFoothold
	var bridge := room.get_node("FootholdBridge") as CrystalFoothold
	var load_ := room.get_node("RailWeight") as HangingLoad
	var lift := room.get_node("Elevator") as KitElevator
	var plate := room.get_node("LiftPlate") as PressurePlate
	var order := room.get_node("Frieze") as LanternOrder
	var gate := room.get_node("Gate") as Gate
	check(p.is_on_floor() and not gate.is_open and not lift.powered, "the loft starts dark, still and shut")
	await shot("loft_1_start")
	# Up the shaft on crystal.
	await walk_to(800.0)
	await hop(900.0)
	await walk_to(1185.0)
	await cast(-1)
	check(low.is_grown and not high.is_grown, "the nearer bud grows first")
	await cast(-1)
	check(high.is_grown, "from far enough back the upper one is in reach")
	await shot("loft_2_footholds")
	await walk_to(985.0)
	await hop(925.0)
	check(absf(p.position.y - 1152.0) < 4.0, "onto the step")
	await hop(850.0)
	check(absf(p.position.y - 1040.0) < 4.0, "onto the first ledge")
	await hop(845.0)
	check(absf(p.position.y - 928.0) < 4.0, "up through the second")
	await hop(720.0)
	check(absf(p.position.y - 832.0) < 4.0, "and to the middle floor")
	await cast(1)
	check(bridge.is_grown, "a spell across the shaft grows the bridge")
	await shot("loft_3_bridge")
	await walk_to(752.0)
	await hop(960.0)
	await walk_to(1225.0)
	check(p.position.x >= 1216.0 and absf(p.position.y - 832.0) < 4.0, "over the shaft")
	# Push from the floor, cut from the pedestal.
	await hop(1345.0)
	check(absf(p.position.y - 736.0) < 4.0, "onto the pedestal")
	await walk_to(1440.0)
	await cast(1, 130)
	check(load_.stop == 1 and not load_.is_cut and absf(load_.held.global_position.x - 1648.0) < 14.0, "from the floor the spell pushes the weight one stop")
	await cast(1, 130)
	check(load_.stop == 2, "and one more, over the opening")
	await cast(1, 130)
	check(load_.stop == 2 and not load_.is_cut, "at the end of the rail it only sways")
	await shot("loft_4_over_hole")
	await walk_to(1425.0)
	await hop(1360.0)
	check(absf(p.position.y - 736.0) < 4.0, "back onto the pedestal")
	await cast(1, 45)
	check(load_.is_cut and load_.is_powered(), "level with the link, the spell cuts it")
	await shot("loft_5_cut")
	await until(func() -> bool: return plate.pressed, 200)
	check(plate.pressed and lift.powered, "the weight falls through the floor onto the plate below and wakes the elevator")
	await cast(1)
	check(load_.is_cut, "a weight doing its work is not called away")
	await walk_to(1535.0)
	await hop(1640.0)
	await walk_to(1700.0)
	await hop(1910.0)
	await walk_to(2120.0)
	await until(func() -> bool: return p.position.y < 452.0 and lift.phase > 0.99, 500)
	check(p.position.y < 452.0, "up to the loft")
	await walk_to(1900.0)
	await shot("loft_6_frieze")
	await cast(-1)
	check(order.progress == 1 and not gate.is_open, "the rose first")
	# Down again: into the shaft room, and through its doorway to the moon.
	await walk_to(2060.0)
	await cast(-1, 20)
	await until(func() -> bool: return p.position.y > 828.0 and lift.phase < 0.01, 500)
	await walk_to(1868.0)
	await walk_to(1845.0)
	await until(func() -> bool: return p.is_on_floor() and p.position.y > 1100.0, 200)
	await walk_to(1000.0)
	await cast(-1, 90)
	check(order.progress == 2, "the moon, through the doorway")
	await walk_to(985.0)
	await hop(925.0)
	await hop(850.0)
	await hop(845.0)
	await hop(720.0)
	await cast(-1)
	check(order.is_complete and gate.is_open, "the cog last, and the gate opens")
	await shot("loft_7_complete")
	await walk_to(752.0)
	await hop(960.0)
	await walk_to(1225.0)
	await hop(1345.0)
	await walk_to(1535.0)
	await hop(1640.0)
	await walk_to(1700.0)
	await hop(1910.0)
	await walk_to(2120.0)
	await until(func() -> bool: return p.position.y < 452.0 and lift.phase > 0.99, 500)
	Input.action_press("move_left")
	await until(func() -> bool: return room.is_solved, 500)
	Input.action_release("move_left")
	check(room.is_solved and not room.off_route, "out by the gate")
	await shut()

func _loft_errors() -> void:
	await open(LOFT)
	var load_ := room.get_node("RailWeight") as HangingLoad
	var order := room.get_node("Frieze") as LanternOrder
	var moon := room.get_node("LanternMoon") as MoonLantern
	var plate := room.get_node("LiftPlate") as PressurePlate
	check(not load_.is_cut and load_.stop == 0 and order.progress == 0, "a retry hangs and darkens everything again")
	check(not load_.held.is_in_group("heavy"), "on its chain it weighs on nothing")
	await cast(1, 0)
	await until(func() -> bool: return moon.lit, 60)
	check(moon.lit, "a lantern can be lit out of turn")
	await until(func() -> bool: return not moon.lit, 90)
	check(not moon.lit and order.progress == 0 and moon.can_receive_moonlight(), "it goes out and can be tried again")
	# Cut too early: the weight lands where it is of no use, and cannot be shoved to the opening.
	await stand(Vector2(1345, 736))
	await cast(1, 110)
	check(load_.is_cut and load_.stop == 0 and absf(load_.held.global_position.y - 832.0) < 3.0, "cut too early it lands on the middle floor")
	await walk_to(1440.0)
	await walk_to(1700.0, 260)
	check(load_.held.global_position.x < 1569.0 and not plate.pressed, "the curb stops anyone shoving it into the opening (x %d)" % int(load_.held.global_position.x))
	await walk_to(1425.0)
	await hop(1360.0)
	await cast(1, 60)
	check(not load_.is_cut and load_.held.get_parent() != room and not load_.held.is_in_group("heavy"), "a spell on the loose end hangs it up again")
	await walk_to(1440.0)
	await cast(1, 130)
	await cast(1, 130)
	await walk_to(1425.0)
	await hop(1360.0)
	await cast(1, 160)
	check(load_.is_cut and plate.pressed, "and the second try works")
	# Standing under it, and shoving it off the plate.
	await stand(Vector2(1700, 1216))
	await walk_to(1880.0, 260)
	check(not plate.pressed, "it can be shoved off the plate")
	await stand(Vector2(1345, 736))
	await cast(1, 60)
	check(not load_.is_cut, "and is called back from there too")
	await stand(Vector2(1792, 1216))
	load_._cut_or_recall()
	await frames(160)
	check(p.is_on_floor() or p.position.y < 1216.0, "it does not trap her when it falls on her")
	await walk_to(1500.0, 200)
	check(p.position.x < 1700.0, "she walks out from under it")
	# Nothing in the opening or the shaft holds her.
	await stand(Vector2(1000, 1216))
	await cast(-1)
	await cast(-1)
	await walk_to(985.0)
	await hop(925.0)
	check(p.position.y < 1156.0, "from the bottom she can always climb again")
	await shut()

func _hour() -> void:
	await open(HOUR)
	var ferry := room.get_node("Ferry") as ClockDeck
	var hang := room.get_node("HangingWeight") as HangingLoad
	var plate := room.get_node("LiftPlate") as PressurePlate
	var lift := room.get_node("Elevator") as KitElevator
	var riser := room.get_node("Riser") as ClockDeck
	var foothold := room.get_node("Foothold") as CrystalFoothold
	await shot("hour_1_start")
	# A cut at the wrong moment costs nothing.
	await walk_to(145.0)
	await hop(225.0)
	await hop(335.0)
	check(absf(p.position.y - 944.0) < 4.0, "up on the ledge")
	await until(func() -> bool: return ferry.position.x > 1120.0, 700)
	await cast(1, 0)
	await until(func() -> bool: return hang.is_cut, 70)
	check(hang.is_cut and not ferry.frozen, "level with the link, the spell cuts the chain")
	await until(func() -> bool: return not hang.is_cut, 400)
	check(not hang.is_cut and hang.held.get_parent() != room, "lost in the pit, the weight is back on its chain")
	# Still the ferry under it.
	await walk_to(590.0)
	await until(func() -> bool: return p.is_on_floor(), 100)
	var stopped := false
	for attempt in 4:
		await until(func() -> bool: return absf(ferry.position.x - 925.0) < 12.0, 900)
		var was := ferry.position.x
		await cast(1, 60)
		print("  ferry %d -> %d frozen %s, she is at %s" % [was, ferry.position.x, ferry.frozen, p.position])
		stopped = ferry.frozen and absf(ferry.position.x - 960.0) < 75.0
		if stopped:
			break
		if ferry.frozen:
			await cast(1, 60)
	check(stopped, "from the bank the spell stills the ferry (x %d)" % int(ferry.position.x))
	var still := ferry.position
	await frames(240)
	check(ferry.position.distance_to(still) < 0.1 and ferry.is_powered(), "it waits as long as she likes")
	await walk_to(525.0)
	await hop(450.0)
	await hop(335.0)
	await cast(1, 110)
	var block := hang.held
	check(hang.is_cut and absf(block.global_position.y - 1088.0) < 3.0, "now the weight lands on it %s" % block.global_position)
	await shot("hour_2_landed")
	await walk_to(590.0)
	await until(func() -> bool: return p.is_on_floor(), 100)
	await cast(1, 30)
	check(not ferry.frozen, "a second spell sets it going")
	var offset := block.global_position.x - ferry.position.x
	await until(func() -> bool: return ferry.position.x < 790.0, 700)
	check(absf(block.global_position.x - ferry.position.x - offset) < 6.0, "the weight rides along (%.1f)" % (block.global_position.x - ferry.position.x - offset))
	await walk_to(block.global_position.x - 62.0, 120)
	await until(func() -> bool: return ferry.position.x > 1138.0, 900)
	check(ferry.rider() == p, "and so does she")
	await cast(1, 40)
	check(ferry.frozen, "riding, she stills it under her own feet")
	await shot("hour_3_aboard")
	await walk_to(1345.0, 500)
	check(plate.pressed and lift.powered, "she shoves the weight ashore onto the plate (x %d)" % int(block.global_position.x))
	if not plate.pressed:
		await shut()
		return
	await hop(1500.0)
	await walk_to(1762.0)
	await until(func() -> bool: return p.position.y < 708.0 and lift.phase > 0.99, 600)
	check(p.position.y < 708.0, "up to the middle floor")
	await walk_to(280.0)
	await until(func() -> bool: return riser.position.y > 698.0, 900)
	await walk_to(110.0)
	check(riser.rider() == p, "onto the rising deck")
	await until(func() -> bool: return riser.position.y < 500.0, 900)
	await cast(1, 40)
	check(foothold.is_grown, "from up there the bud under the loft is in reach")
	await until(func() -> bool: return riser.position.y < 484.0, 900)
	await cast(1, 40)
	check(riser.frozen and riser.position.y < 500.0, "and the deck can be stilled at the top (y %d)" % int(riser.position.y))
	await shot("hour_4_top")
	await walk_to(205.0)
	await hop(340.0)
	check(absf(p.position.y - 384.0) < 4.0, "onto the crystal")
	await walk_to(470.0)
	await hop(560.0)
	check(absf(p.position.y - 288.0) < 4.0, "onto the loft")
	Input.action_press("move_right")
	await until(func() -> bool: return room.is_solved, 400)
	Input.action_release("move_right")
	check(room.is_solved, "and out")
	await shut()
	await open(HOUR)
	check(not (room.get_node("Ferry") as ClockDeck).frozen and not (room.get_node("Foothold") as CrystalFoothold).is_grown and not (room.get_node("HangingWeight") as HangingLoad).is_cut, "a retry sets the hour going again")
	await shut()

func _add(path: String, at: Vector2, values := {}) -> Node2D:
	var piece := (load(path) as PackedScene).instantiate() as Node2D
	piece.position = at
	for key: String in values:
		piece.set(key, values[key])
	room.add_child(piece)
	return piece

func _kit() -> void:
	room = load("res://templates/chamber_template.tscn").instantiate() as KitChamber
	add_child(room)
	p = room.get_node("Player") as Player
	await frames(20)
	await stand(Vector2(200, 640))
	# A crate on a chain is an ordinary crate once cut.
	var hung := _add("res://kit/hanging_weight.tscn", Vector2(520, 200), {"contents": load("res://props/crate.tscn"), "chain_length": 422.0}) as HangingLoad
	await frames(5)
	check(not hung.held.is_in_group("carryable"), "a crate on a chain cannot be carried off")
	await cast(1)
	check(hung.is_cut, "a chain with its link at her height is cut from the floor")
	await frames(60)
	check(hung.held.is_in_group("carryable") and hung.held.is_in_group("hook_target"), "then it is an ordinary crate")
	await walk_to(hung.held.position.x - 45.0)
	await tap("hand")
	await frames(60)
	check(p.carried == hung.held and not hung.can_recall(), "and is never pulled out of her hands")
	await tap("hand", 40)
	await frames(60)
	hung.queue_free()
	hung.held.queue_free()
	await frames(5)
	check(not room.has_node(NodePath("HangingWeightLink")), "a removed weight leaves nothing behind")
	# Pushed left as well as right, and never past the rail.
	await stand(Vector2(900, 640))
	var rail := _add("res://kit/rail_weight.tscn", Vector2(400, 300), {"chain_length": 230.0, "start_stop": 2, "cuttable": false}) as HangingLoad
	await frames(5)
	await cast(-1, 140)
	check(rail.stop == 1, "a spell flying left pushes it left")
	await cast(-1, 140)
	await cast(-1, 140)
	check(rail.stop == 0 and not rail.is_cut, "it stops at the end, and without a link it cannot be cut")
	rail.queue_free()
	# Wiring.
	var gate := _add("res://kit/gate.tscn", Vector2(1100, 640)) as Gate
	var foothold := _add("res://kit/crystal_foothold.tscn", Vector2(640, 560), {"grows": 1}) as CrystalFoothold
	var wire := (load(OPS.WIRE) as PackedScene).instantiate()
	wire.set("inputs", OPS.paths_from(room, [foothold]))
	wire.set("outputs", OPS.paths_from(room, [gate]))
	room.add_child(wire)
	await frames(5)
	foothold.receive_moonlight()
	await frames(10)
	check(gate.is_open, "a grown foothold can work a machine")
	var crate := _add("res://props/crate.tscn", Vector2(560, 420))
	await frames(90)
	check(absf(crate.position.y - 538.0) < 4.0, "crystal carries a weight dropped on it (y %d)" % int(crate.position.y))
	for file: String in ["hanging_weight", "rail_weight", "clock_deck", "crystal_foothold", "moon_lantern", "lantern_order"]:
		var piece := (load("res://kit/" + file + ".tscn") as PackedScene).instantiate()
		check(OPS.is_source(piece), file + " can be connected from the dock")
		piece.free()
	check(StopwatchRecords.ROOMS[-1] == "lamplighters_loft" and StopwatchRecords.next_scene("spore_mycelium_heart") == LOFT, "the loft follows the Mycelium Heart")
	await shut()
