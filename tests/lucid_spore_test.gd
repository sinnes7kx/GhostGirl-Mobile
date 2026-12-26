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
func capture(label: String) -> void:
	var folder := OS.get_environment("GHOST_GIRL_CAPTURE_DIR")
	if folder.is_empty() or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	check(image.save_png(folder.path_join(label + ".png")) == OK,"capture " + label)

func _run() -> void:
	var room = preload("res://rooms/prototypes/lucid_spore_room.tscn").instantiate()
	add_child(room)
	var p: Player = room.get_node("Player")
	await frames(30)
	await capture("spore-sea-start")
	check(p.is_on_floor() and not room.latched,"safe start")
	var hud := room.get_node("HUD")
	var slate: Color = hud._title_material.get_shader_parameter("plaque_shadow")
	check(slate == Color("28204b"),"Lucid title uses violet biome ink")
	check(room.get_node("DistantSpores") is CPUParticles2D and room.get_node("NearSpores") is CPUParticles2D,"two layers of ambient spores")
	check(room.get_node("Mushroom/CapLight").self_modulate.a > room.get_node("CrownMushroom/CapLight").self_modulate.a,"lit cargo cap reads brighter than the dormant cap")
	var before_pause: int = hud._run_time_ms()
	get_tree().paused = true
	await frames(24)
	check(hud._run_time_ms() == before_pause,"stopwatch holds while paused")
	get_tree().paused = false
	Input.action_press("move_right")
	for i in 60:
		await frames(1)
		if p.position.x >= 396.0:
			break
	Input.action_release("move_right")
	await frames(12)
	var touch: TouchControls = hud.touch
	touch._touch_down(1,touch._buttons()["spell"])
	await frames(2)
	touch._touch_up(1)
	var stone := p.get("_conjured_stone") as RigidBody2D
	check(is_instance_valid(stone),"touch spell button summons moonstone")
	await frames(120)
	check(room.get_node("Mushroom").bounces==0,"suspension does not trigger mushroom")
	await frames(220)
	check(room.bounced_stone,"released stone physically contacts mushroom")
	if is_instance_valid(stone):
		print("Stone landing position: ",stone.global_position)
	check(room.latched and room.get_node("Gate").is_open,"bounced stone reaches pressure plate")
	await capture("spore-sea-relay")
	await frames(650)
	var gate := room.get_node("Gate") as Gate
	check(gate.is_open,"gate stays open after block expires")
	check(not gate.raised,"unlocked gate waits for her")
	p.global_position = gate.global_position+Vector2(-140,-1)
	await frames(60)
	check(gate.retract_into_floor and is_equal_approx(gate._lift,gate.height) and gate._shape.disabled and room.get_node("GateFrame").position == gate.position,"gate retracts fully between floor-mounted tracks")
	Input.action_press("move_right")
	for i in 480:
		await frames(1)
		if room.is_solved:
			break
	Input.action_release("move_right")
	check(room.get_node("CrownMushroom").bounces > 0,"player rides the powered spring")
	check(room.is_solved,"actual balcony exit completes Spore Sea")
	var done_time: int = hud._last_displayed_ms
	await frames(20)
	check(done_time > 0 and hud._last_displayed_ms == done_time,"stopwatch freezes at the finish")
	room.queue_free()
	await frames(3)
	print("RESULT %d failures" % failures)
	await preload("res://tests/test_shutdown.gd").finish(self,failures)
