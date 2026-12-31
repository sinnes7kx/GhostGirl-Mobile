extends Node
## Portals: visible in play, and a fall into one becomes an equal flight out of the other.
const PORTAL_A := preload("res://kit/portal.tscn")
const PORTAL_B := preload("res://kit/portal-b.tscn")
const BLOCK := preload("res://props/block.tscn")
const CRATE := preload("res://props/crate.tscn")
const PLAYER := preload("res://player/player.tscn")
const FLOOR := 850.0
var failures := 0
var room: Node2D
var left: Portal2D
var right: Portal2D
var girl: Player

func _ready() -> void:
	_run.call_deferred()

func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1

func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func _run() -> void:
	room = Node2D.new()
	add_child(room)
	var ground := BLOCK.instantiate()
	ground.position = Vector2(-400, FLOOR)
	ground.size = Vector2(2000, 200)
	room.add_child(ground)
	left = PORTAL_A.instantiate()
	right = PORTAL_B.instantiate()
	left.position = Vector2(168, FLOOR)
	right.position = Vector2(833, FLOOR)
	for portal: Portal2D in [left, right]:
		portal.rotation = -PI / 2
		room.add_child(portal)
	left.linked_portal = right
	right.linked_portal = left
	girl = PLAYER.instantiate()
	girl.name = "Player"
	girl.position = Vector2(500, FLOOR)
	room.add_child(girl)
	await frames(10)
	for portal: Portal2D in [left, right]:
		check(portal.get_node("Sprite2D").is_visible_in_tree(), "portal picture is visible in play")
	check(left.get_node("Sprite2D").transform == right.get_node("Sprite2D").transform and left.get_node("CollisionShape2D").transform == right.get_node("CollisionShape2D").transform, "both portals share one shape and picture frame")
	await _fall(left, right, 450.0)
	await _fall(right, left, 450.0)
	await _step_in()
	await _crate()
	print("RESULT %d failures" % failures)
	await preload("res://tests/test_shutdown.gd").finish(self, failures)

func _fall(into: Portal2D, out: Portal2D, drop: float) -> void:
	await _settle()
	girl.global_position = Vector2(into.mouth_center().x, FLOOR - drop)
	girl.velocity = Vector2.ZERO
	girl.reset_physics_interpolation()
	var bank := girl.get_node("GameplayFeedback") as GameplayFeedback
	bank._streams.clear()
	var fastest := 0.0
	for i in 90:
		await get_tree().physics_frame
		if absf(girl.global_position.x - out.mouth_center().x) < 100.0:
			break
		fastest = maxf(fastest, girl.velocity.y)
	check(absf(girl.global_position.x - out.mouth_center().x) < 100.0, "a fall comes out of the other portal")
	check(fastest > 1000.0 and -girl.velocity.y > fastest * 0.93, "fall speed %.0f becomes upward speed %.0f" % [fastest, -girl.velocity.y])
	check(bank._streams.has("portal_in") and bank._streams.has("portal_out"), "both portal sounds play")
	var top := girl.global_position.y
	for i in 70:
		await get_tree().physics_frame
		top = minf(top, girl.global_position.y)
	check(FLOOR - top > drop, "she rises %.0f from a drop of %.0f" % [FLOOR - top, drop])

func _settle() -> void:
	girl.global_position = Vector2(500, FLOOR - 2)
	girl.velocity = Vector2.ZERO
	await frames(40)

func _step_in() -> void:
	await _settle()
	girl.global_position = Vector2(320, FLOOR - 1)
	Input.action_press("move_left")
	var through := false
	for i in 60:
		await get_tree().physics_frame
		if absf(girl.global_position.x - 833.0) < 110.0:
			through = true
			break
	Input.action_release("move_left")
	check(through, "walking onto a portal carries her through")
	check(girl.velocity.y < -300.0, "and lifts her gently out")

func _crate() -> void:
	await _settle()
	var crate := CRATE.instantiate() as Crate
	crate.position = Vector2(168, FLOOR - 400)
	room.add_child(crate)
	var through := false
	for i in 120:
		await get_tree().physics_frame
		if absf(crate.global_position.x - 833.0) < 100.0:
			through = true
			break
	check(through, "a crate travels too")
	await frames(2)
	check(crate.linear_velocity.y < -500.0, "and keeps its speed (%.0f)" % -crate.linear_velocity.y)
