extends Node
## Plays a room with real input. Level tests extend this and override play().
## `-- --shots=<folder>` in a window saves pictures; `-- --part=<name>` runs one part.
var failures := 0
var shots := ""
var part := ""
var room: Room
var p: Player

func _ready() -> void:
	for word in OS.get_cmdline_user_args():
		if word.begins_with("--shots="):
			shots = word.trim_prefix("--shots=")
		if word.begins_with("--part="):
			part = word.trim_prefix("--part=")
	_go.call_deferred()

func play() -> void:
	pass

func _go() -> void:
	await play()
	print("RESULT %d failures" % failures)
	await preload("res://tests/test_shutdown.gd").finish(self, failures)

func check(ok: bool, label: String) -> bool:
	print(("PASS " if ok else "FAIL ") + label + ("" if ok or not is_instance_valid(p) else "   [she is at %s]" % p.position))
	if not ok:
		failures += 1
	return ok

func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func until(done: Callable, limit := 600) -> bool:
	for i in limit:
		if done.call():
			return true
		await frames(1)
	return done.call()

func shot(title: String) -> void:
	if shots.is_empty() or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(shots.path_join(title + ".png"))

func tap(action: String, held := 2) -> void:
	Input.action_press(action)
	await frames(held)
	Input.action_release(action)

func walk_to(x: float, limit := 700) -> void:
	var right := x > p.position.x
	var action := "move_right" if right else "move_left"
	Input.action_press(action)
	await until(func() -> bool: return (p.position.x >= x) if right else (p.position.x <= x), limit)
	Input.action_release(action)
	await frames(15)

## Jump, steer to x, and wait to land.
func hop(x: float) -> void:
	var right := x > p.position.x
	var action := "move_right" if right else "move_left"
	Input.action_press(action)
	Input.action_press("jump")
	await frames(3)
	await until(func() -> bool: return (p.position.x >= x) if right else (p.position.x <= x), 70)
	Input.action_release(action)
	await until(func() -> bool: return p.is_on_floor(), 120)
	Input.action_release("jump")
	await frames(10)

func land(limit := 400) -> void:
	await frames(4)
	await until(func() -> bool: return p.is_on_floor(), limit)
	await frames(10)

func cast(way: int, wait := 60) -> void:
	p.facing = way
	await tap("spell")
	await frames(wait)

func at_height(tiles: float, slack := 5.0) -> bool:
	return p.is_on_floor() and absf(p.position.y - tiles * 64.0) < slack

func open(path: String) -> void:
	room = (load(path) as PackedScene).instantiate() as Room
	add_child(room)
	p = room.get_node("Player") as Player
	await frames(30)

func shut() -> void:
	room.queue_free()
	await frames(3)

func stand(at: Vector2) -> void:
	p.global_position = at
	p.velocity = Vector2.ZERO
	p.reset_physics_interpolation()
	await frames(20)
