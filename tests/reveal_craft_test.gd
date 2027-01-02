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
	var room := load("res://rooms/checkerboard_sacristy.tscn").instantiate() as Room
	var watch := room.get_node("HiddenWatch")
	var path := "user://reveal_fixture.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	watch.save_path = path
	add_child(room)
	await frames(20)
	var p := room.get_node("Player") as Player
	var hud = room.get_node("HUD")
	check(not watch.revealed and not watch.collected and not watch.is_processing() and not watch.visible,"starts hidden and animation inactive")
	p.position = Vector2(100, p.position.y)
	watch.update_reveal(p,true)
	await frames(2)
	check(watch.revealed and watch.visible and not watch.collected and not room.route_qualified,"remote reveal is not collection or route qualification")
	check(hud._title.text=="Secret revealed!" and hud._title_plate.visible and hud._title_material.get_shader_parameter("plaque_shadow")==Color("462432"),"rose gold title announcement")
	watch.update_reveal(p,false)
	check(watch.revealed,"revelation stays latched")
	check(watch.is_processing() and watch.visual_size<1.0 and watch.PICKUP_REACH>=45.0,"revealed watch animates, small, with its full pickup reach")
	# Sample the actual animation callback deterministically, independently of
	# rendering frame rate. The physics pickup origin must never move.
	var origin: Vector2 = watch.global_position
	watch._turn_clock = 0.0
	watch._bob_clock = 0.0
	watch._process(watch.bob_period*0.25)
	check(is_equal_approx(watch._bob_offset.y,watch.bob_height),"gentle lower bob extremum")
	watch._process(watch.bob_period*0.5)
	check(is_equal_approx(watch._bob_offset.y,-watch.bob_height),"gentle upper bob extremum")
	watch._turn_clock = 0.0
	watch._process(watch.half_turn_seconds)
	check(is_equal_approx(watch._turn_angle,PI),"half turn reaches 180 degrees")
	watch._process(watch.half_turn_seconds)
	check(is_zero_approx(watch._turn_angle) and watch.global_position==origin,"rotation reverses without moving pickup origin")
	await frames(210)
	check(not hud._title_plate.visible,"announcement slides away")
	watch.update_reveal(p,true)
	await frames(2)
	check(not hud._title_plate.visible,"repeat condition does not replay announcement")
	p.global_position = watch.global_position+Vector2(0,40)
	watch.update_reveal(p,false)
	check(watch.collected and room.route_qualified and not watch.is_processing(),"physical pickup after condition ends stops animation")
	var effect: Node2D
	for child in room.get_children():
		if child.get_script()==preload("res://effects/watch_pickup.gd"):
			effect = child
	check(is_instance_valid(effect) and not watch.visible,"world pickup flourish exists independently of hidden watch")
	await frames(65)
	check(not is_instance_valid(effect),"pickup flourish expires")
	var saved := ConfigFile.new()
	check(saved.load(path)==OK and saved.get_value("watches",watch.watch_id,false),"pickup persisted")
	room.queue_free()
	await frames(4)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var hub = load("res://rooms/seamstress.tscn").instantiate()
	add_child(hub)
	await frames(2)
	var cos = preload("res://autoload/cosmetics.gd").new()
	cos.save_path = "user://craft_fixture.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(cos.save_path))
	cos.owned.append({"id":"hook_bleeding_heart","tier":2,"tint":0,"wear":1,"shimmer":false,"roll_seed":42})
	cos.thread = 100
	hub._cos = cos
	hub._open_shop(false)
	hub._open_collection("*")
	var entry: Dictionary = cos.item("hook_bleeding_heart")
	hub._try_on(entry,1)
	var cost: int = cos.THREAD_COST[entry.tier]
	check(hub._craft_button.visible and not hub._craft_button.disabled,"discovered cosmetic can craft selected tint")
	hub._craft_button.pressed.emit()
	check(cos.owned.size()==2 and cos.thread==100-cost and cos.owned.back().tint==1,"button spends exact thread and grants selected tint")
	check(hub._craft_button.disabled and not cos.craft(entry.id,1),"duplicate rejected")
	check(not cos.craft(entry.id,-1) and not cos.craft(entry.id,999),"invalid tints rejected")
	cos.load_game()
	check(cos.owned.size()==2 and cos.thread==100-cost,"crafted look and thread persist")
	hub.queue_free()
	await frames(3)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(cos.save_path))
	cos.free()
	print("RESULT %d failures" % failures)
	await preload("res://tests/test_shutdown.gd").finish(self,failures)
