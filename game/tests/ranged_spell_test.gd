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
func cast() -> void:
	Input.action_press("spell")
	await frames(2)
	Input.action_release("spell")
	await frames(90)
func _run() -> void:
	var room := load("res://rooms/moon_lock.tscn").instantiate() as Room
	add_child(room)
	var p := room.get_node("Player") as Player
	await frames(15)
	p.global_position = Vector2(220,970)
	p.velocity = Vector2.ZERO
	p.facing = 1
	await frames(12)
	check(p.is_on_floor() and p.spell_range==720.0,"longer spell range with grounded caster")
	var wall := Block.new()
	wall.position = Vector2(450,840)
	wall.size = Vector2(20,130)
	room.add_child(wall)
	await frames(3)
	await cast()
	check(not room.lower_powered,"wall blocks real projectile to legacy seal")
	wall.queue_free()
	await frames(3)
	Input.action_press("spell")
	await frames(2)
	Input.action_release("spell")
	check(not room.lower_powered,"legacy seal waits for projectile impact")
	await frames(90)
	check(room.lower_powered and room.get_node("MoonLift").powered,"legacy seal activates from more than 350 units away")
	check(not room.upper_powered,"distant shot preserves separate upper seal prerequisite")
	var target := MoonTarget.new()
	target.position = Vector2(420,830)
	target.show_marker = false
	var hits := [0]
	target.activated.connect(func() -> void: hits[0] += 1)
	room.add_child(target)
	Controls.hook_pad_active = true
	Controls.hook_pad_aim = (target.position-(p.position+Vector2(30,-66))).normalized()
	await cast()
	Controls.hook_pad_active = false
	Controls.hook_pad_aim = Vector2.ZERO
	check(hits[0]==1,"diagonally aimed spell activates repeatable receiver")
	p.spell_range = 100.0
	Controls.hook_pad_active = true
	Controls.hook_pad_aim = (target.position-(p.position+Vector2(30,-66))).normalized()
	await cast()
	Controls.hook_pad_active = false
	Controls.hook_pad_aim = Vector2.ZERO
	check(hits[0]==1,"Inspector range limits projectile reach")
	print("RESULT %d failures" % failures)
	await preload("res://tests/test_shutdown.gd").finish(self,failures)
