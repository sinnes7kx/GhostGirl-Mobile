extends Node
## Regression fixture uses Level 1 gap, pressure plate and gate coordinates.
func floor_at(pos: Vector2, width: float) -> void:
	var floor_body := StaticBody2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(width, 200)
	var s := CollisionShape2D.new()
	s.shape = rect
	floor_body.position = pos + Vector2(width/2,100)
	floor_body.add_child(s)
	add_child(floor_body)
func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
func _ready() -> void:
	_run.call_deferred()
func _run() -> void:
	floor_at(Vector2(0,620),760)
	floor_at(Vector2(1060,620),540)
	var plate := PressurePlate.new()
	plate.name = "Plate"
	plate.position = Vector2(1240,620)
	add_child(plate)
	var gate := Gate.new()
	gate.position = Vector2(1420,620)
	gate.plate = NodePath("../Plate")
	add_child(gate)
	var p := Player.new()
	p.position = Vector2(220,620)
	add_child(p)
	var c := Crate.new()
	c.position = Vector2(404,318)
	add_child(c)
	await frames(10)
	p.pick_up(c)
	Input.action_press("move_right")
	for i in 200:
		if p.global_position.x >= 735:
			break
		await frames(1)
	Input.action_release("move_right")
	await frames(30)
	print("player",p.global_position," launch ",p.throw_origin())
	Input.action_press("hand")
	await frames(2)
	Input.action_release("hand")
	await frames(150)
	print("crate landed at ",c.global_position," speed ",c.linear_velocity)
	var ok := plate.pressed and gate.is_open and absf(c.global_position.y-598.0)<5.0
	print(("PASS " if ok else "FAIL ") + "Level 1 gap throw lands on real plate and opens gate")
	print("RESULT ",ok)
	await preload("res://tests/test_shutdown.gd").finish(self, 0 if ok else 1)
