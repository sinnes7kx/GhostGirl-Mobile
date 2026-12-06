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
	for subset in range(1,256):
		var state := int(spec.initial)
		var answer: Array[int] = []
		for i in 8:
			if (subset & (1<<i)) != 0:
				state ^= int(spec.masks[i])
				answer.append(i)
		if state==255:
			return answer
	return []
func _run() -> void:
	var valid := true
	# Cross-language contract fixture (also asserted by server/test_daily.py).
	var fixture := G.build(20261206)
	check(fixture.initial == 154 and fixture.masks == [41,194,28,13,84,161,82,162] and fixture.positions[0] == Vector2(606,1220),"daily generator matches server contract fixture")
	for seed in range(20260101,20261232):
		var spec := G.build(seed)
		var solution := solve(spec)
		valid = valid and solution.size()==4 and spec.initial!=255
	check(valid,"all generated test seeds have exactly four distinct solution moves")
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
	check(room.state==255 and room.moves.size()==4 and room.get_node("Gate").is_open,"real moon spell solves all relays")
	p.global_position = Vector2(2510,1300)
	p.velocity = Vector2.ZERO
	await frames(20)
	check(room.is_solved and room.elapsed_ms>=0,"actual exit completes offline daily")
	print("RESULT %d failures" % failures)
	await preload("res://tests/test_shutdown.gd").finish(self,failures)
