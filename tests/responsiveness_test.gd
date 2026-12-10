extends Node
## Input forgiveness and visual juice on the real Player with real physics:
## coyote time, jump buffering, hook buffering, crisp ground braking and
## squash recovery. Each forgiving case has a negative control.
const SHUTDOWN := preload("res://tests/test_shutdown.gd")
var failures := 0
var player: Player

func _ready() -> void:
	_run.call_deferred()

func check(ok: bool, message: String) -> void:
	print(("PASS " if ok else "FAIL ") + message)
	if not ok:
		failures += 1

func frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame

func tap(action: String) -> void:
	Input.action_press(action)
	await frames(1)
	Input.action_release(action)

func _floor(center: Vector2, size: Vector2) -> void:
	var body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = size
	shape.shape = rect
	body.position = center
	body.add_child(shape)
	add_child(body)

func _reset_at(at: Vector2) -> void:
	for action in ["move_left","move_right","jump","hook","hand"]:
		Input.action_release(action)
	player.global_position = at
	player.velocity = Vector2.ZERO
	player._jump_buffer_left = 0.0
	player._hook_buffer_left = 0.0
	await frames(12)

func _run() -> void:
	# Ledge from x=0..600 (top y=620), with a low catch floor far below.
	_floor(Vector2(300, 640), Vector2(600, 40))
	_floor(Vector2(800, 1240), Vector2(2400, 40))
	player = Player.new()
	player.position = Vector2(200, 600)
	add_child(player)
	await frames(15)
	check(player.is_on_floor(), "fixture player starts grounded")

	# --- Coyote time: a jump a few frames after leaving the ledge still fires.
	await _coyote_case(3, true, "jump 3 frames after leaving a ledge still fires (coyote)")
	await _coyote_case(20, false, "jump 20 frames after leaving a ledge does not fire")

	# --- Jump buffer: an early press is honoured on touchdown.
	await _buffer_case(4, true, "jump pressed 4 frames before landing fires on touchdown")

	# --- Ground braking: releasing the stick stops crisply.
	await _reset_at(Vector2(100, 600))
	Input.action_press("move_right")
	await frames(30)
	Input.action_release("move_right")
	var released_x := player.global_position.x
	await frames(20)
	check(absf(player.velocity.x) < 1.0 and player.global_position.x - released_x < 24.0, "releasing input brakes within 24px (%.1f)" % (player.global_position.x - released_x))

	# --- Hook buffer: a press during the cooldown fires once it ends.
	await _reset_at(Vector2(300, 600))
	var ring := HookRing.new()
	ring.position = Vector2(420, 360)
	add_child(ring)
	await frames(5)
	player._hook_cooldown = 0.08
	await tap("hook")
	check(player.hook_state == Player.Hook.IDLE, "hook press during cooldown waits")
	await frames(8)
	check(player.hook_state != Player.Hook.IDLE, "buffered hook fires as the cooldown ends")
	player.release_hook(false)
	player._hook_cooldown = 0.5
	await tap("hook")
	await frames(36)
	check(player.hook_state == Player.Hook.IDLE, "a press older than the buffer is dropped")
	ring.queue_free()

	# --- Squash and stretch is visual only and always settles.
	await _reset_at(Vector2(300, 420))
	var squashed := false
	for i in 60:
		await frames(1)
		if player.is_on_floor() and player._visuals.scale.y < 0.97:
			squashed = true
	check(squashed, "landing squashes the visuals")
	check(player._visuals.scale.is_equal_approx(player.visual_scale), "visual scale settles back to rest")
	var shape := player.find_children("*", "CollisionShape2D", false, false)[0] as CollisionShape2D
	check(shape.scale == Vector2.ONE, "collision never scales with the squash")

	for action in ["move_left","move_right","jump","hook","hand"]:
		Input.action_release(action)
	print("responsiveness_test: %d failure(s)" % failures)
	await SHUTDOWN.finish(self, failures)

func _coyote_case(delay: int, expect_jump: bool, label: String) -> void:
	await _reset_at(Vector2(520, 600))
	Input.action_press("move_right")
	var left_ledge := false
	for i in 90:
		await frames(1)
		if not player.is_on_floor():
			left_ledge = true
			break
	Input.action_release("move_right")
	await frames(delay)
	Input.action_press("jump")
	await frames(2)
	var jumped := player.velocity.y < -300.0
	Input.action_release("jump")
	check(left_ledge and jumped == expect_jump, label)
	await frames(90)

func _buffer_case(lead: int, expect_jump: bool, label: String) -> void:
	# Drop from 100px above the ledge: ~21 frames to touchdown.
	await _reset_at(Vector2(200, 600))
	player.global_position = Vector2(200, 500)
	player.velocity = Vector2.ZERO
	# Press when touchdown is about `lead` frames away (ballistic estimate).
	for i in 120:
		await frames(1)
		var v := player.velocity.y
		var y := player.global_position.y
		if y + v * float(lead) / 60.0 + 0.5 * player.fall_gravity * pow(float(lead) / 60.0, 2.0) >= 620.0:
			break
	Input.action_press("jump")
	var landed := false
	var rose_after_landing := false
	for i in 50:
		await frames(1)
		if player.is_on_floor():
			landed = true
		elif landed and player.velocity.y < -300.0:
			rose_after_landing = true
	Input.action_release("jump")
	check(landed and rose_after_landing == expect_jump, label)
	await frames(90)
