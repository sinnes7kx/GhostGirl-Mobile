extends SceneTree

const HUD = preload("res://ui/hud.gd")
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1

func _run() -> void:
	root.size = Vector2i(1280, 720)
	for action in ["move_left", "move_right", "hook", "hand", "jump"]:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
	var host := Node2D.new()
	root.add_child(host)
	var hud := HUD.new()
	host.add_child(hud)
	await process_frame
	var t: TouchControls = hud.touch
	t.configure(false, 1.0, 0.35)
	var r := t._safe_rect()
	var b := t._buttons()
	check(b.hook.x < b.jump.x and b.hook.x > r.get_center().x, "right hand layout")
	var all_inside := true
	for action: String in b:
		var p: Vector2 = b[action]
		var radius := t._radius(action)
		all_inside = all_inside and r.has_point(p-Vector2.ONE*radius) and r.has_point(p+Vector2.ONE*radius)
	check(all_inside, "button hit areas fit viewport")
	t._touch_down(1, b.hook)
	t._touch_down(2, b.hook)
	t._touch_up(1)
	check(Input.is_action_pressed("hook"), "duplicate fingers keep action held")
	t._touch_up(2)
	check(not Input.is_action_pressed("hook"), "last finger releases action")
	t._touch_down(3, Vector2(r.position.x+150, r.end.y-120))
	t._pad_pos = t._pad_origin+Vector2(65,0)
	t._apply_pad()
	t._touch_down(4, b.jump)
	check(Input.is_action_pressed("move_right") and Input.is_action_pressed("jump"), "movement and jump coexist")
	hud._open_pause()
	await process_frame
	check(paused and not Input.is_action_pressed("move_right") and not Input.is_action_pressed("jump"), "pause releases touch input")
	hud._close_pause()
	check(not paused and t.visible, "resume restores controls")
	t.configure(true, 1.2, 0.35)
	b = t._buttons()
	check(b.hook.x > b.jump.x and b.hook.x < r.get_center().x, "mirrored left hand layout")
	t._touch_down(5, b.hand)
	t.hide()
	check(not Input.is_action_pressed("hand"), "hiding clears held actions")
	t.show()
	t._touch_down(6, b.spell)
	check(not t._button_fingers.has(6), "unavailable spell does not fire")
	t.configure(false, 1.0, 0.35)
	await process_frame
	print("RESULT %d failures" % failures)
	quit(failures)
