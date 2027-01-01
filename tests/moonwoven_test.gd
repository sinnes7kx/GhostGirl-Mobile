extends "res://tests/level_driver.gd"
## Level 10: the weight through the trapdoor, then up the two towers by falling.
const ROOM := "res://rooms/moonwoven_passage.tscn"

func play() -> void:
	await open(ROOM)
	var seal := room.get_node("Seal") as MoonSwitch
	var load_ := room.get_node("Weight") as HangingLoad
	var plate := room.get_node("Plate") as PressurePlate
	var gate := room.get_node("Gate") as Gate
	var low := room.get_node("WestLow")
	check(at_height(14) and not low.active and not gate.is_open, "she starts on the west bank, the way unwoven")
	await shot("l10_1_start")
	await walk_to(350.0)
	await cast(1)
	check(low.active and not room.get_node("EastLow").active, "the seal weaves this tower and unravels the far one")
	await walk_to(880.0)
	check(at_height(14), "she walks over into the loom hall")
	await cast(1, 100)
	check(load_.is_cut and not plate.pressed, "the cut weight is caught by the woven floor")
	await shot("l10_2_weight")
	await cast(-1, 90)
	check(not seal.is_powered() and plate.pressed and gate.is_open, "the seal lets it fall through onto the plate")
	await walk_to(780.0)
	await walk_to(590.0, 120)
	await shot("l10_3_fall")
	await until(func() -> bool: return p.position.x > 1500.0, 200)
	print("  flying out at ", p.velocity)
	await land()
	check(at_height(12.75), "the first fall lands her on the low floor of the east tower")
	await shot("l10_4_east")
	await cast(1, 20)
	await until(func() -> bool: return p.position.x < 1000.0, 200)
	await land()
	check(at_height(11), "the floor lets her go, and the west tower catches her higher")
	await cast(1, 20)
	await until(func() -> bool: return p.position.x > 1500.0, 200)
	await land()
	check(at_height(8.75), "and the east tower higher still")
	await shot("l10_5_top")
	Input.action_press("move_right")
	await until(func() -> bool: return room.is_solved, 400)
	Input.action_release("move_right")
	check(room.is_solved and not room.off_route, "out through the open gate")
	await shut()
	await _secret()
	await _recover()

func _secret() -> void:
	await open(ROOM)
	await stand(Vector2(1850, 560))
	await cast(1, 20)
	await until(func() -> bool: return p.position.x < 1000.0, 200)
	print("  rising at ", p.velocity)
	await land()
	check(at_height(7.75), "one fall more reaches the gallery nobody can see from below")
	await shot("l10_6_secret")
	await walk_to(140.0)
	check(room.route_qualified and room.get_node("HiddenWatch").collected, "where the watch is hidden")
	await shut()

## Falling beside the portals, or arriving with the wrong floors woven, never strands her.
func _recover() -> void:
	await open(ROOM)
	await walk_to(440.0)
	await land()
	check(at_height(20), "beside the portal there is a floor to stand on")
	await hop(700.0)
	await walk_to(1504.0)
	await until(func() -> bool: return at_height(14), 500)
	check(at_height(14), "the lift takes her back to the loom hall")
	await walk_to(1300.0)
	await shut()
