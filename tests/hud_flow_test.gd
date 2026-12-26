extends Node
## Owns the fixture separately from the active game scene, so real scene
## replacement exercises the same restart and completion code as players.
var failures := 0
func _ready() -> void:
	_run.call_deferred()
func check(ok: bool,label: String) -> void:
	print(("PASS " if ok else "FAIL ")+label)
	if not ok:
		failures += 1
func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
func _run() -> void:
	var tree := get_tree()
	var room := load("res://rooms/weighed_door.tscn").instantiate() as Room
	tree.root.add_child(room)
	tree.current_scene = room
	await frames(20)
	var hud = room.get_node("HUD")
	check(hud._restart is Button and not hud._restart.disabled,"visible one-tap restart button")
	check(hud.scene_file_path=="res://ui/room_hud.tscn" and hud._bar.scene_file_path=="res://ui/room_hud_bar.tscn","campaign HUD uses authored layout resources")
	check(is_equal_approx(hud._restart.size.x,hud._restart.size.y),"restart hitbox remains square")
	check(hud._pause.get_parent() == hud._restart.get_parent() and hud._pause.size == hud._restart.size and hud._pause.icon != hud._restart.icon,"matched pause and restart medallions share one control group")
	var clock := hud._bar.find_child("SpeedrunClock",true,false) as VBoxContainer
	check(clock != null and clock.get_child_count() == 2 and hud._personal_best.text.begins_with("Best"),"transparent timer shows run and personal best")
	check(hud._bar.find_children("*","TextureRect",true,false).is_empty() and hud._bar.find_children("*","Label",true,false).size()==3,"clock and title reveal no secret count")
	var title: Label = hud._title
	var face := title.get_theme_font("font")
	var label_width := face.get_string_size(title.text,HORIZONTAL_ALIGNMENT_LEFT,-1,title.get_theme_font_size("font_size")).x
	var title_box: StyleBox = hud._title_plate.get_theme_stylebox("panel")
	check(label_width + title_box.get_minimum_size().x < hud._title_plate.size.x,"room name sits inside the engraved title margins")
	var clock_face := hud._speed_timer.get_theme_font("font") as FontVariation
	check(clock_face != null and clock_face.base_font.resource_path.ends_with("Lora.ttf"),"clock uses bundled Lora type")
	if clock_face != null:
		var widths := Vector2(clock_face.get_string_size("0:00.000",HORIZONTAL_ALIGNMENT_LEFT,-1,25).x,clock_face.get_string_size("1:11.111",HORIZONTAL_ALIGNMENT_LEFT,-1,25).x)
		check(is_equal_approx(widths.x,widths.y),"clock digits use a stable advance")
	check(hud._title_plate.material is ShaderMaterial and hud._title_intro.is_valid(),"opening title gleam is active")
	var hint = room.get_node("Crate/IntroHint")
	check(hint._opacity==0.0,"first-room hint does not appear immediately")
	check(hud._title_plate.visible and is_equal_approx(hud._title_plate.position.y,0.0),"title starts in its original slot")
	check(not hud._hint.visible and hud._hint.text.is_empty(),"no instructional HUD text")
	var pause_origin: Vector2 = hud._pause.position
	var restart_origin: Vector2 = hud._restart.position
	await frames(120)
	check(hud._title_plate.visible and is_equal_approx(hud._title_plate.modulate.a,1.0),"title holds for about two and a half seconds")
	await frames(24)
	check(hud._title_plate.visible and hud._title_plate.position.y<0.0 and hud._title_plate.modulate.a<1.0,"title rises and fades")
	await frames(186)
	check(not hud._title_plate.visible and is_zero_approx(hud._title_plate.modulate.a),"title fully disappears")
	check(hud._pause.position==pause_origin and hud._restart.position==restart_origin,"pause and restart do not move")
	check(hint._opacity>0.5,"delayed purple corner hint appears")
	var player := room.get_node("Player") as Player
	player.pick_up(room.get_node("Crate") as Crate)
	await frames(60)
	check(hint.completed and hint._opacity==0.0,"hint clears after object interaction")
	check(float(hud._title_material.get_shader_parameter("gleam"))==0.0,"title gleam finishes without repeating")
	hud._open_pause()
	check(tree.paused and hud._pause_home.visible and not hud._pause_settings.visible,"pause opens illustrated home only")
	var source = preload("res://ui/menu_texture_source.gd")
	if source.texture("exact_pause")!=null:
		check(hud._exact_pause.available and hud._exact_pause.is_visible_in_tree() and not hud._pause_canvas.is_visible_in_tree(),"real pause painting replaces the generated UI")
		check(hud._exact_pause.painting.get_size()==Vector2(862,941),"pause retains source resolution")
	hud._show_pause_settings()
	check(hud._pause_settings.visible and not hud._pause_home.visible,"settings replaces pause rather than sharing its panel")
	if source.texture("exact_settings")!=null:
		check(hud._exact_settings.available and hud._exact_settings.is_visible_in_tree() and not hud._pause_canvas.is_visible_in_tree(),"real settings painting replaces generated controls")
		check(hud._exact_settings.canvas.get_node("MasterSlider") is HSlider,"painted settings still has native editable sliders")
	var sliders: Array[Node] = hud._pause_settings.find_children("*","HSlider",true,false)
	check(not sliders.is_empty() and sliders[0].get_theme_stylebox("slider") is StyleBoxTexture,"pause uses texture-backed sliders")
	hud._show_pause_home()
	hud._close_pause()
	check(not tree.paused and not hud._menu.visible,"return to gameplay without modal")
	var old_id := room.get_instance_id()
	room.get_node("Crate").position.x += 120
	var key := InputEventKey.new()
	key.physical_keycode = KEY_R
	key.pressed = true
	hud._unhandled_key_input(key)
	check(not Controls.scene_veil.active,"old R binding no longer restarts")
	check(hud._restart.tooltip_text=="Restart room (F1)","restart tooltip matches keyboard shortcut")
	key.physical_keycode = KEY_F1
	key.echo = true
	hud._unhandled_key_input(key)
	check(not Controls.scene_veil.active,"held F1 echo does not restart")
	key.echo = false
	hud._unhandled_key_input(key)
	check(Controls.scene_veil.active and not Controls.scene_to("res://rooms/lantern_bride.tscn"),"restart veil rejects competing scene requests")
	await frames(65)
	room = tree.current_scene as Room
	check(not Controls.scene_veil.active and not tree.paused,"restart fade settles and unpauses")
	check(is_instance_valid(room) and room.get_instance_id()!=old_id and room.scene_file_path.ends_with("weighed_door.tscn"),"restart reloads actual room after eased veil")
	check(absf(room.get_node("Crate").position.x-404.0)<8.0 and not room.is_solved,"restart resets puzzle objects")
	hud = room.get_node("HUD")
	check(hud._title_plate.visible and not hud._hint.visible,"restart restores intro title without instructional text")
	check(hud.completion_destination().ends_with("lantern_bride.tscn"),"campaign uses configured next room")
	(room.get_node("Gate") as Gate).set_open(true)
	room._on_exit()
	check(not room.off_route,"leaving by the open gate is the ordinary way")
	check(hud._transitioning and Controls.scene_veil.active and not hud.reward.visible,"ordinary completion starts veil without random reward or continue prompt")
	await frames(85)
	room = tree.current_scene as Room
	check(not Controls.scene_veil.active and not tree.paused,"level transition reveals and resumes new room")
	check(is_instance_valid(room) and room.scene_file_path.ends_with("lantern_bride.tscn"),"campaign advances automatically after fade")
	if is_instance_valid(room):
		var next_hud = room.get_node("HUD")
		next_hud.next_room = ""
		check(next_hud.completion_destination().ends_with("checkerboard_sacristy.tscn"),"missing scene link recovers from campaign order")
		tree.current_scene = self
		room.queue_free()
	await frames(35)
	print("RESULT %d failures" % failures)
	await preload("res://tests/test_shutdown.gd").finish(self,failures)
