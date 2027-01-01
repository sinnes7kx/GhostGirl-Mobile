extends "res://tests/level_driver.gd"
## Level 12: up by adding the stone, and up again by taking it away.
const ROOM := "res://rooms/ancient_reliquary.tscn"
var scale_: Node2D

func deck(side: int) -> float:
	return scale_._decks[side].global_position.y

func play() -> void:
	await open(ROOM)
	scale_ = room.get_node("Scale")
	var seal := room.get_node("SealWest") as MoonSwitch
	check(at_height(19) and not scale_.right_down, "the west deck waits at the floor")
	await shot("l12_1_start")
	await walk_to(690.0)
	check(p.is_on_floor() and absf(p.position.y - deck(0)) < 5.0, "she steps onto it")
	await cast(1)
	await until(func() -> bool: return p.position.y < 772.0, 500)
	await frames(30)
	check(seal.is_powered() and p.position.y < 772.0, "the stone pulls the far deck down and her up")
	await shot("l12_2_up")
	await walk_to(300.0)
	check(at_height(12), "off onto the gallery")
	var rising := room.get_node("ClockDeck") as ClockDeck
	await until(func() -> bool: return rising.position.y > 762.0, 900)
	await walk_to(150.0)
	await until(func() -> bool: return rising.position.y < 356.0, 900)
	check(rising.rider() == p, "the clock deck carries her to the crown")
	Input.action_press("move_right")
	Input.action_press("jump")
	await until(func() -> bool: return p.position.x > 330.0, 120)
	Input.action_release("move_right")
	Input.action_release("jump")
	await land()
	check(at_height(5.5), "onto the crown")
	await cast(1, 110)
	check(room.get_node("Crystal").is_powered(), "one crystal holds a weight")
	await shot("l12_3_crown")
	var cargo: Crate = null
	for child in room.get_children():
		if child is Crate:
			cargo = child
	await walk_to(cargo.position.x - 46.0)
	await tap("hand")
	await frames(60)
	check(p.carried == cargo, "she takes it")
	await walk_to(250.0)
	await land()
	check(p.position.y > 740.0, "down to the gallery")
	await walk_to(700.0)
	await frames(30)
	check(absf(p.position.y - deck(0)) < 5.0 and deck(0) < 772.0, "even the two of them are lighter than the stone")
	await tap("hand", 40)
	await frames(70)
	check(p.carried == null and absf(cargo.position.x - scale_._decks[0].global_position.x) < 120.0, "the weight stays on the west deck (x %d)" % int(cargo.position.x))
	# Down by the edge, under the wall and onto the other deck.
	await walk_to(560.0)
	await walk_to(300.0)
	await frames(10)
	Input.action_press("move_left")
	await until(func() -> bool: return p.position.y > 1000.0, 600)
	Input.action_release("move_left")
	await land()
	await _east()
	await shut()
	await _without_weight()
	await _watch()

func _east() -> void:
	await walk_to(1400.0)
	check(absf(p.position.y - deck(1)) < 5.0 and deck(1) > 1180.0, "the stone holds the east deck down for her")
	await shot("l12_4_east")
	await cast(1)
	await until(func() -> bool: return p.position.y < 772.0, 500)
	await frames(30)
	check(p.position.y < 772.0, "without the stone the crate outweighs her and up she goes")
	await shot("l12_5_exit")
	Input.action_press("move_right")
	await until(func() -> bool: return room.is_solved, 400)
	Input.action_release("move_right")
	check(room.is_solved, "out by the east gallery")

## Forgetting the crate costs nothing but the walk.
func _without_weight() -> void:
	await open(ROOM)
	scale_ = room.get_node("Scale")
	await walk_to(900.0)
	await cast(1)
	await until(func() -> bool: return deck(1) > 1185.0, 500)
	await walk_to(1400.0)
	await cast(1)
	await frames(240)
	check(deck(1) > 1185.0 and p.position.y > 1180.0, "alone she only holds the deck down")
	await walk_to(900.0)
	await until(func() -> bool: return deck(0) > 1185.0, 500)
	check(deck(0) > 1185.0, "and once she steps off the west deck comes back for her")
	await shut()

func _watch() -> void:
	await open(ROOM)
	await stand(Vector2(560, 352))
	room.get_node("Crystal").receive_moonlight()
	await frames(20)
	await cast(1, 110)
	await walk_to(820.0)
	check(room.route_qualified, "behind the second crystal the watch is waiting")
	await shut()
