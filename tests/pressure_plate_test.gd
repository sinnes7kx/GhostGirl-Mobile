extends Node
var failures := 0
var edges: Array[bool] = []
func _ready() -> void:
	_run.call_deferred()
func check(ok: bool,label: String) -> void:
	print(("PASS " if ok else "FAIL ")+label)
	if not ok:
		failures += 1
func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
func walk(p: Player,x: float) -> void:
	var action := "move_right" if x>p.position.x else "move_left"
	Input.action_press(action)
	for i in 180:
		await frames(1)
		if (p.position.x>=x if action=="move_right" else p.position.x<=x):
			break
	Input.action_release(action)
	await frames(20)
func _run() -> void:
	var floor := StaticBody2D.new()
	floor.position = Vector2(500,670)
	var collision := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(1000,100)
	collision.shape = rect
	floor.add_child(collision)
	add_child(floor)
	var plate := PressurePlate.new()
	plate.name = "Plate"
	plate.position = Vector2(320,620)
	add_child(plate)
	plate.changed.connect(func(value: bool) -> void: edges.append(value))
	var socket := PressurePlate.new()
	socket.player_can_activate = false
	socket.position = Vector2(530,620)
	add_child(socket)
	var gate := Gate.new()
	gate.position = Vector2(800,620)
	gate.plate = NodePath("../Plate")
	add_child(gate)
	var p := Player.new()
	p.position = Vector2(100,620)
	add_child(p)
	var bank := p.get_node("GameplayFeedback") as GameplayFeedback
	await frames(20)
	check(not plate.pressed and not gate.is_open,"empty plate is off")
	await walk(p,320)
	check(p.is_on_floor() and plate.pressed and gate.is_open,"actual walking player activates plate and connected gate")
	await frames(40)
	check(plate._contact_light==1.0 and not plate.is_processing() and edges==[true],"steady light sleeps and held contact emits once")
	Input.action_press("jump")
	await frames(5)
	Input.action_release("jump")
	check(not plate.pressed and not gate.is_open,"jump releases pressure without waiting for visual fade")
	await frames(100)
	check(p.is_on_floor() and plate.pressed and edges==[true,false,true],"landing on same plate activates again")
	var cargo := Crate.new()
	cargo.position = Vector2(320,598)
	add_child(cargo)
	await frames(25)
	await walk(p,530)
	check(plate.pressed and gate.is_open and edges==[true,false,true],"cargo keeps switch on as player leaves")
	check(not socket.pressed,"player cannot bypass dedicated cargo socket")
	cargo.queue_free()
	await frames(30)
	check(not plate.pressed and not gate.is_open and edges==[true,false,true,false],"last occupant leaving releases exactly once")
	check(plate._contact_light==0.0 and not plate.is_processing(),"release glow returns to idle and sleeps")
	var weight := Crate.new()
	weight.position = Vector2(530,598)
	add_child(weight)
	await frames(30)
	check(socket.pressed,"dedicated socket still accepts real cargo")
	var down := (bank._streams["plate"] as Array)[0] as AudioStreamWAV
	var up := (bank._streams["plate_release"] as Array)[0] as AudioStreamWAV
	check(down!=null and up!=null and down.get_length()>up.get_length() and down.data!=up.data,"distinct mechanical activation and release cues cached in existing spatial bank")
	check(plate.get_node("ActivationGlow").material.blend_mode==CanvasItemMaterial.BLEND_MODE_ADD,"additive glow layer independent of painted surface")
	print("RESULT %d failures" % failures)
	await preload("res://tests/test_shutdown.gd").finish(self,failures)
