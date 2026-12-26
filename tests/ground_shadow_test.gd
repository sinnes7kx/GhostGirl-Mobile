extends Node
## Her shadow and the crate's lie on the floor below them, fade with height and end where the floor ends.
var failures := 0

func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		failures += 1

func _ready() -> void:
	var room := (load("res://rooms/weighed_door.tscn") as PackedScene).instantiate()
	add_child(room)
	var player := room.get_node("Player") as Player
	var crate := room.get_node("Crate") as Crate
	var hers := player.get_node("GroundShadow") as GroundShadow
	var its := crate.get_node("GroundShadow") as GroundShadow
	for i in 40:
		await get_tree().physics_frame
	check(hers.visible and hers.height < 1.0, "it lies under her feet")
	check(its.visible and its.height < 1.0, "it lies under the crate on its ledge")
	var firm := hers._alpha
	Input.action_press("jump")
	for i in 16:
		await get_tree().physics_frame
	Input.action_release("jump")
	check(hers.height > 50.0 and hers._alpha < firm, "it grows fainter while she is in the air")
	check(absf(hers.global_position.y - 620.0) < 2.0, "it stays on the floor while she jumps")
	crate.freeze = true
	crate.global_position = Vector2(910, 420)
	for i in 3:
		await get_tree().physics_frame
	check(not its.visible, "nothing lies over the open pit")
	crate.global_position = Vector2(752, 590)
	for i in 3:
		await get_tree().physics_frame
	check(its.visible and its.position.x + its._span.y + crate.global_position.x < 763.0, "it ends at the edge of the floor")
	await preload("res://tests/test_shutdown.gd").finish(self, failures)
