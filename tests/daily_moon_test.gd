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
func walk_to(p: Player,x: float,limit: int = 1000) -> void:
	var action := "move_right" if x>p.position.x else "move_left"
	Input.action_press(action)
	for i in limit:
		await frames(1)
		if (p.position.x>=x if action=="move_right" else p.position.x<=x):
			break
	Input.action_release(action)
	await frames(15)

func cast() -> void:
	Input.action_press("spell")
	await frames(2)
	Input.action_release("spell")
	await frames(55)

func board_from_left(p: Player,deck: MoonLift) -> void:
	await walk_to(p,deck.position.x-110.0)
	Input.action_press("jump")
	Input.action_press("move_right")
	for i in 60:
		await frames(1)
		if p.position.x>=deck.position.x-12.0:
			break
	Input.action_release("jump")
	Input.action_release("move_right")
	await frames(90)
	check(deck.has_rider() and deck.phase<0.01,"daily lift waits at lower dock while boarded")
	await cast()
	await frames(270)

func solve_floor(p: Player,room: Room,answer: Array[int],first: int,last: int) -> void:
	for index in answer:
		if index<first or index>=last:
			continue
		var station: Vector2 = room.stations[index]
		await walk_to(p,station.x-100.0)
		if p.facing<0:
			Input.action_press("move_right")
			await frames(1)
			Input.action_release("move_right")
			await frames(15)
		var before: int = room.moves.size()
		var origin := p.global_position+Vector2(30.0*p.facing,-66.0)
		var offset := station-origin
		var ready := p.is_on_floor() and absf(p.velocity.x)<=30.0 and offset.length()<=145.0 and absf(offset.y)<=65.0 and offset.x*p.facing>=-12.0
		print("relay ",index+1," player ",p.position," target ",station," facing ",p.facing," grounded ",p.is_on_floor()," velocity ",p.velocity," offset ",offset)
		check(ready,"walk reaches valid casting position for relay %d" % (index+1))
		await cast()
		check(room.moves.size()==before+1 and room.moves.back()==index,"walk and cast at relay %d" % (index+1))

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
		# Beside the first lift, not on its deck: from there a spell calls the lift instead.
		p.global_position = Vector2(maxf(station.x-100.0,575.0),station.y+80.0)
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
	# Start a fresh known Mastery layout and solve it from spawn using only
	# movement, jump and spell inputs: no position or state injection.
	room.queue_free()
	await frames(3)
	room = load("res://rooms/daily_moon_circuit.tscn").instantiate() as Room
	add_child(room)
	room._begin_practice()
	room._apply_seed(20261207)
	p = room.get_node("Player") as Player
	var lower := room.get_node("Lift") as MoonLift
	var upper := room.get_node("UpperLift") as MoonLift
	var answer := solve(G.build(20261207))
	await frames(15)
	await solve_floor(p,room,answer,0,4)
	check(lower.phase<0.01 and absf(p.position.y-1300.0)<8.0 and p.position.x>900.0,"walk crosses flush lower dock without unintended departure")
	await board_from_left(p,lower)
	check(lower.phase>=0.99 and absf(p.position.y-600.0)<8.0,"normal movement boards first lift")
	await solve_floor(p,room,answer,4,8)
	await board_from_left(p,upper)
	check(upper.phase>=0.99 and absf(p.position.y+100.0)<8.0,"normal movement reaches third floor")
	await solve_floor(p,room,answer,8,11)
	check(room.state==room.full and room.moves.size()==6,"complete Mastery circuit using input only")
	await walk_to(p,2200.0)
	await cast()
	await frames(240)
	check(upper.phase<0.01 and absf(p.position.y-592.0)<8.0,"upper lift returns rider without time window")
	await walk_to(p,400.0)
	await cast()
	await frames(240)
	check(lower.phase<0.01 and absf(p.position.y-1300.0)<8.0,"lower lift returns rider to exit floor")
	await walk_to(p,2510.0)
	check(room.is_solved,"Mastery level completed entirely through real player inputs")
	print("RESULT %d failures" % failures)
	await preload("res://tests/test_shutdown.gd").finish(self,failures)
