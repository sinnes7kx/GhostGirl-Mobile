extends Node
## Deliver synthetic screen events through the viewport, not private touch handlers.
var failures := 0
var touch: TouchControls
func _ready() -> void:
	_run.call_deferred()
func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ")+label)
	if not ok:
		failures += 1
func finger(index: int, pos: Vector2, pressed: bool, canceled := false) -> void:
	var e := InputEventScreenTouch.new()
	e.index = index
	e.position = pos
	e.pressed = pressed
	e.canceled = canceled
	get_viewport().push_input(e, true)
func drag(index: int, pos: Vector2, relative: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = index
	e.position = pos
	e.relative = relative
	get_viewport().push_input(e, true)
func neutral() -> bool:
	return Controls.hook_pad_aim.is_zero_approx() and not Input.is_action_pressed("move_left") and not Input.is_action_pressed("move_right")
func _run() -> void:
	touch = TouchControls.new()
	add_child(touch)
	await get_tree().process_frame
	for mirror in [false,true]:
		touch.configure(mirror,1.2,0.35)
		var r := touch._safe_rect()
		var p := Vector2(r.end.x-3.0 if mirror else r.position.x+3.0,r.end.y-3.0)
		var dx := -1.0 if mirror else 1.0
		var label := "mirrored" if mirror else "default"
		finger(1,p,true)
		check(touch._pad_finger==1 and Controls.hook_pad_active and neutral(),label+" corner press neutral")
		var small := Vector2(dx*2.0,-2.0)
		drag(1,p+small,small)
		check(neutral(),label+" tiny corner drag stays in dead zone")
		var up := Vector2(0,-60)
		drag(1,p+up,up-small)
		check(Controls.hook_pad_aim.is_equal_approx(Vector2.UP) and not Input.is_action_pressed("move_left") and not Input.is_action_pressed("move_right"),label+" upward aim has no phantom movement")
		var diag := Vector2(dx*45.0,-45.0)
		drag(1,p+diag,diag-up)
		var action := "move_left" if mirror else "move_right"
		check(Input.is_action_pressed(action) and Controls.hook_pad_aim.is_equal_approx(diag.normalized()),label+" diagonal aim and movement")
		var hook: Vector2 = touch._buttons()["hook"]
		finger(2,hook,true)
		check(Input.is_action_pressed("hook") and Input.is_action_pressed(action),label+" independent hook finger retains movement")
		finger(2,hook,false,true)
		check(not Input.is_action_pressed("hook") and Input.is_action_pressed(action),label+" canceled hook leaves pad held")
		drag(1,p,-diag)
		check(neutral(),label+" returning to actual touch origin is neutral")
		finger(1,p,false,true)
		check(neutral() and not Controls.hook_pad_active and touch._pad_finger==-1,label+" canceled pad releases aim")
		finger(3,p,true)
		drag(3,p+diag,diag)
		finger(4,hook,true)
		touch.hide()
		check(neutral() and not Controls.hook_pad_active and not Input.is_action_pressed("hook"),label+" hide clears both fingers")
		touch.show()
		finger(3,p,false)
		finger(4,hook,false)
	print("RESULT %d failures" % failures)
	await preload("res://tests/test_shutdown.gd").finish(self,failures)
