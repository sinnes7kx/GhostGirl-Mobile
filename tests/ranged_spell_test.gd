extends Node
const Orb = preload("res://player/moon_orb_effect.gd")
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
	var seal_hits := [0]
	var seal := room.add_spell_target(Vector2(650,914),func() -> void: seal_hits[0] += 1)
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
	check(seal_hits[0]==0,"wall blocks real projectile to a seal")
	wall.queue_free()
	await frames(3)
	Input.action_press("spell")
	await frames(2)
	Input.action_release("spell")
	check(seal_hits[0]==0,"distant seal waits for projectile impact")
	var orb: Node2D
	for child in room.get_children():
		if child.get_script()==Orb:
			orb = child
			break
	check(is_instance_valid(orb),"real spell creates redesigned projectile")
	check(p._moon_arc.active(),"a crescent of moonlight answers the spell")
	await frames(9)
	check(is_instance_valid(orb) and orb._trail.size()>=4 and orb._trail.size()<=Orb.MAX_TRAIL_POINTS,"bounded trail records actual flight")
	if is_instance_valid(orb) and orb._trail.size()>=2:
		check(orb._trail.back().distance_to(orb.global_position)<0.1 and orb._life(0)<orb._life(orb._trail.size()-1),"trail follows projectile and fades toward tail")
	for i in 80:
		if not is_instance_valid(orb) or orb._impact:
			break
		await frames(1)
	check(is_instance_valid(orb) and orb._accepted and orb._impact,"confirmed hit enters distinct impact effect")
	await frames(19)
	check(is_instance_valid(orb) and orb._trail.is_empty(),"afterglow remains while trail dissipates")
	await frames(40)
	check(not is_instance_valid(orb),"spell effect frees itself after impact")
	check(seal_hits[0]==1 and is_instance_valid(seal),"distant seal activates from more than 350 units away")
	check(not room.tide_high,"the room's own gem, out of its line, stays asleep")
	seal.enabled = false
	var target := MoonTarget.new()
	target.position = Vector2(420,830)
	target.show_marker = false
	var hits := [0]
	target.activated.connect(func() -> void: hits[0] += 1)
	room.add_child(target)
	var motion := InputEventMouseMotion.new()
	motion.position = Vector2(0,0)
	Input.parse_input_event(motion)
	await cast()
	check(hits[0]==1,"nearby diagonal receiver is assisted without cursor aiming")
	Controls.hook_pad_active = true
	Controls.hook_pad_aim = (target.position-(p.position+Vector2(30,-66))).normalized()
	await cast()
	Controls.hook_pad_active = false
	Controls.hook_pad_aim = Vector2.ZERO
	check(hits[0]==2,"deliberate pad aim remains available")
	p.spell_range = 100.0
	Controls.hook_pad_active = true
	Controls.hook_pad_aim = (target.position-(p.position+Vector2(30,-66))).normalized()
	await cast()
	Controls.hook_pad_active = false
	Controls.hook_pad_aim = Vector2.ZERO
	check(hits[0]==2,"Inspector range limits projectile reach")
	print("RESULT %d failures" % failures)
	await preload("res://tests/test_shutdown.gd").finish(self,failures)
