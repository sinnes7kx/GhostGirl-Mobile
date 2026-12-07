extends Node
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
func _run() -> void:
	var room := load("res://templates/circuit_example.tscn").instantiate() as Room
	add_child(room)
	await frames(20)
	var p := room.get_node("Player") as Player
	var gate := room.get_node("Gate") as Gate
	var crate := room.get_node("Crate") as Crate
	var floor_node := room.get_node("LeftFloor") as Block
	check(p.is_on_floor(),"scene-based player starts grounded")
	check(floor_node.get_node("CollisionShape2D").shape.size==floor_node.size,"instance size controls real collision")
	check(floor_node.find_children("*","CollisionShape2D",true,false).size()==1,"no duplicate runtime collision")
	check(not floor_node.get_node("EditorPreview").visible,"editor guides never appear in play")
	check(p.walk_speed==Player.SPEED and p.hook_range==Player.HOOK_RANGE,"existing default movement preserved")
	p.spell_range = 120.0
	p.global_position = Vector2(480,700)
	p.velocity = Vector2.ZERO
	p.facing = 1
	await frames(12)
	Input.action_press("spell")
	await frames(2)
	Input.action_release("spell")
	await frames(90)
	check(room.get_node("Bridge").active,"actual spell triggers signal-wired bridge")
	crate.global_position = Vector2(1210,678)
	PhysicsServer2D.body_set_state(crate.get_rid(),PhysicsServer2D.BODY_STATE_TRANSFORM,Transform2D(0.0,crate.global_position))
	await frames(35)
	check(gate.is_open,"native plate signal opens gate without room-specific script")
	var scenery := load("res://props/animated_scenery.tscn").instantiate() as Sprite2D
	room.add_child(scenery)
	await frames(60)
	check(absf(scenery.rotation)>0.02 and scenery.texture!=null,"editable textured scenery animates during play")
	print("RESULT %d failures" % failures)
	await preload("res://tests/test_shutdown.gd").finish(self,failures)
