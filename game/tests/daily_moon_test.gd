extends Node
const G = preload("res://daily/daily_generator.gd")
var failures := 0
func _ready() -> void:
	_run.call_deferred()
func check(ok: bool,label: String) -> void:
	print(("PASS " if ok else "FAIL ")+label)
	if not ok:
		failures += 1
func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
func solve(spec: Dictionary) -> Array[int]:
	for subset in range(1,int(spec.full)+1):
		var state := int(spec.initial)
		var answer: Array[int] = []
		for i in int(spec.count):
			if (subset & (1<<i)) != 0:
				state ^= int(spec.masks[i])
				answer.append(i)
		if state==int(spec.full):
			return answer
	return []
func _run() -> void:
	var valid := true
	# Exact shared fixtures for all three difficulty tiers.
	var fixture_1 := G.build(20261206)
	check(fixture_1.initial == 416 and fixture_1.count == 10 and fixture_1.minimum == 5 and fixture_1.masks == [161,770,44,28,280,37,704,193,274,578] and fixture_1.positions[0] == Vector2(630,1220),"daily generator matches server tier 1")
	var fixture_2 := G.build(20261207)
	check(fixture_2.initial == 628 and fixture_2.count == 11 and fixture_2.minimum == 6 and fixture_2.masks == [1537,546,324,168,1104,42,84,392,388,515,1041] and fixture_2.positions[0] == Vector2(627,1220),"daily generator matches server tier 2")
	var fixture_0 := G.build(20261208)
	check(fixture_0.initial == 102 and fixture_0.count == 8 and fixture_0.minimum == 4 and fixture_0.masks == [131,19,140,76,50,112,104,133] and fixture_0.positions[0] == Vector2(667,1220),"daily generator matches server tier 0")
	for seed in range(20260101,20261232,7):
		var spec := G.build(seed)
		var solution := solve(spec)
		valid = valid and solution.size()==int(spec.minimum) and spec.initial!=spec.full
	check(valid,"generated fixtures have the advertised unique parity solution size")
	var room := load("res://rooms/daily_moon_circuit.tscn").instantiate() as Room
	add_child(room)
	room._begin_practice()
	var p := room.get_node("Player") as Player
	await frames(15)
	check(p.is_on_floor() and room.started and not room.get_node("Gate").is_open,"daily practice begins grounded with sealed exit")
	var spec := G.build(room.seed_value)
	await frames(900)
	check(room.state==int(spec.initial),"waiting never changes daily puzzle")
	for index in solve(spec):
		var station: Vector2 = room.stations[index]
		p.global_position = station+Vector2(-100,80)
		p.velocity = Vector2.ZERO
		p.facing = 1
		await frames(12)
		Input.action_press("spell")
		await frames(2)
		Input.action_release("spell")
		await frames(55)
	check(room.state==int(spec.full) and room.moves.size()==int(spec.minimum) and room.get_node("Gate").is_open,"real moon spell solves all relays")
	p.global_position = Vector2(2510,1300)
	p.velocity = Vector2.ZERO
	await frames(20)
	check(room.is_solved and room.elapsed_ms>=0,"actual exit completes offline daily")
	print("RESULT %d failures" % failures)
	await preload("res://tests/test_shutdown.gd").finish(self,failures)
