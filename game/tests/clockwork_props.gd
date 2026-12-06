extends SceneTree

const HeavyBlock = preload("res://props/sacristy_block.gd")
const FragileTile = preload("res://props/fragile_tile.gd")
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1

func frames(count: int) -> void:
	for i in count:
		await physics_frame

func _run() -> void:
	for action in ["move_left", "move_right"]:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
	var room := Node2D.new()
	root.add_child(room)
	var floor_body := StaticBody2D.new()
	var floor_shape := CollisionShape2D.new()
	var floor_rect := RectangleShape2D.new()
	floor_rect.size = Vector2(1000, 40)
	floor_shape.shape = floor_rect
	floor_body.position = Vector2(500, 220)
	floor_body.add_child(floor_shape)
	room.add_child(floor_body)
	var player := CharacterBody2D.new()
	player.name = "Player"
	player.position = Vector2(95, 200)
	room.add_child(player)
	var block := HeavyBlock.new()
	block.position = Vector2(150, 200)
	room.add_child(block)
	await frames(5)
	check(block.is_in_group("heavy") and not block.is_in_group("carryable") and not block.is_in_group("hook_target"), "block is heavy only")
	Input.action_press("move_right")
	await frames(10)
	Input.action_release("move_right")
	check(block.position.x > 150, "block responds to nearby player push")
	block.latched = true
	player.position.x = block.position.x - 55
	var x: float = block.position.x
	Input.action_press("move_right")
	await frames(10)
	Input.action_release("move_right")
	check(is_equal_approx(block.position.x, x), "latched block stays put")
	block.respawn()
	await frames(5)
	check(absf(block.position.x - 150) < 0.1 and not block.latched, "block respawns at authored location")
	var tile := FragileTile.new()
	tile.position = Vector2(500, 140)
	room.add_child(tile)
	check(tile.get("_sprite").texture != null, "tile works before artwork is installed")
	tile.collapse(0.1)
	await frames(60)
	check(tile.fallen and tile.get("_shape").disabled, "collapsed tile loses collision")
	print("RESULT %d failures" % failures)
	quit(failures)
