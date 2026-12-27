extends Node
## Headless checks: cosmetics odds/pity/save, and the room's puzzle actually solves with real physics.
## Run: Godot_v4.7.1-stable_win64_console.exe --headless --path game res://tests/run_tests.tscn

var failures := 0


func _ready() -> void:
	_run.call_deferred()


func check(ok: bool, what: String) -> void:
	print(("  PASS " if ok else "  FAIL ") + what)
	if not ok:
		failures += 1


func _run() -> void:
	var cos: Node = get_node("/root/Cosmetics")
	cos.save_path = "user://test_wardrobe.json"
	_test_cosmetics(cos)
	await _test_room()
	cos.reset()
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_wardrobe.json"))
	print("RESULT: %s (%d failures)" % ["OK" if failures == 0 else "FAILED", failures])
	get_tree().quit(failures)


func _test_cosmetics(cos: Node) -> void:
	print("cosmetics")
	var odds_sum := 0.0
	for o: float in cos.TIER_ODDS:
		odds_sum += o
	check(is_equal_approx(odds_sum, 100.0), "base odds sum to 100%")
	for tier in cos.TIER_NAMES.size():
		check(not cos.items_of_tier(tier).is_empty(), "tier %s has items" % cos.TIER_NAMES[tier])

	# Distribution: 20k rolls with a fixed seed. Pity lifts Rose+ a little above base, never below.
	cos.reset()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1234
	var counts := [0, 0, 0, 0, 0]
	var longest_without_rose := 0
	var since := 0
	for i in 20000:
		var r: Dictionary = cos.roll(rng)
		counts[r.tier] += 1
		since = 0 if r.tier >= 2 else since + 1
		longest_without_rose = maxi(longest_without_rose, since)
	print("    tiers: ", counts)
	check(absf(counts[0] / 200.0 - 52.0) < 6.0, "Faded near 52%")
	# An Eternal piece without a finished painting is not in the chests, and its odds are shown as zero.
	if cos.chest_pool(4).is_empty():
		check(counts[4] == 0 and cos.current_odds()[4] == 0.0, "an empty tier is never rolled nor promised")
	else:
		check(counts[4] > 150 and counts[4] < 600, "Eternal is rare but reachable")
	check(longest_without_rose < cos.PITY_ROSE, "pity: never %d rolls without Rose+" % cos.PITY_ROSE)

	# Pity odds shown to the player match what is applied.
	cos.reset()
	cos.rolls_since_rose = cos.PITY_ROSE - 1
	var shown: Array = cos.current_odds()
	check(shown[0] == 0.0 and shown[1] == 0.0 and absf(shown[2] + shown[3] + shown[4] - 100.0) < 0.01, "pity odds shown honestly")

	# Determinism and save round-trip.
	cos.reset()
	var a := RandomNumberGenerator.new(); a.seed = 7
	var first: Dictionary = cos.roll(a)
	cos.reset()
	var b := RandomNumberGenerator.new(); b.seed = 7
	check(cos.roll(b).code == first.code, "same seed, same roll code")
	cos.equip(0)
	cos.thread = 9
	cos.save_game()
	cos.load_game()
	check(cos.owned.size() == 1 and cos.thread == 9 and cos.equipped.has(cos.item(first.id).slot), "save/load round-trip")
	check(not cos.grant_purchase("not_a_sku"), "unknown SKU is refused")
	check(get_node("/root/Store").is_available() == false, "store reports unavailable without billing")


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _test_room() -> void:
	print("room: The Weighed Door")
	var room: Node = load("res://rooms/weighed_door.tscn").instantiate()
	add_child(room)
	await _frames(20)
	check(room.get_node("Player").get_script() != null and room.get_script() != null, "room scripts compiled")
	if failures > 0:
		return
	var player: Player = room.get_node("Player")
	var crate: Crate = room.get_node("Crate")
	var gate: Gate = room.get_node("Gate")
	check(player.is_on_floor(), "player stands on the floor")

	# 1. Hook pulls the crate down from the ledge.
	player.global_position = Vector2(220, 620)
	player.facing = 1
	await _frames(5)
	check(player.candidate == crate, "crate is the glowing auto-target")
	Input.action_press("hook"); await _frames(1); Input.action_release("hook")
	await _frames(60)
	check(player.carried == crate, "hook pulled the crate into her hands")

	# 2. Carry to the pit edge and throw onto the plate.
	Input.action_press("move_right")
	while player.global_position.x < 735.0:
		await get_tree().physics_frame
	Input.action_release("move_right")
	await _frames(30)
	Input.action_press("hand"); await _frames(2); Input.action_release("hand")
	await _frames(150)
	print("    crate landed at ", crate.global_position)
	check(gate.is_open, "thrown crate weighs the plate and opens the gate")

	# 3. Swing across the pit on the ring.
	player.facing = 1
	await _frames(5)
	check(player.candidate is HookRing, "ring is the auto-target at the pit edge")
	Input.action_press("hook"); await _frames(1); Input.action_release("hook")
	Input.action_press("move_right")
	var released := false
	for i in 400:
		await get_tree().physics_frame
		if not released and player.hook_state == Player.Hook.SWINGING and player.global_position.x > 960.0 and player.velocity.x > 0.0:
			Input.action_press("jump"); await get_tree().physics_frame; Input.action_release("jump")
			released = true
		if player.global_position.x > 1500.0 or room.is_solved:
			break
	Input.action_release("move_right")
	print("    player ended at ", player.global_position)
	check(released, "she swung and released")
	check(room.is_solved, "she crossed the pit, walked through the gate and solved the room")
	room.queue_free()
