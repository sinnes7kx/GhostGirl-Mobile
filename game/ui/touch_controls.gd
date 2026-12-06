class_name TouchControls
extends Control
## Two-thumb controls drawn in code: a floating move pad on the left 40% and three buttons on the right.
## Drives the same input actions as the keyboard, so gameplay code never knows the difference.

const BUTTON_RADIUS := 52.0
const PAD_RADIUS := 74.0
const DEAD_ZONE := 14.0

var _pad_finger := -1
var _pad_origin := Vector2.ZERO
var _pad_pos := Vector2.ZERO
var _button_fingers := {}   ## finger index -> action


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	get_viewport().size_changed.connect(queue_redraw)


## Button centres follow the safe area so notches and rounded corners never cover them.
func _buttons() -> Dictionary:
	var r := _safe_rect()
	var br := r.end
	return {
		"jump": br + Vector2(-80, -86),
		"hook": br + Vector2(-200, -64),
		"hand": br + Vector2(-170, -190),
	}


func _safe_rect() -> Rect2:
	var vp := get_viewport_rect()
	var safe := Rect2(DisplayServer.get_display_safe_area())
	var screen := Vector2(DisplayServer.screen_get_size())
	if safe.size.x <= 0.0 or screen.x <= 0.0 or not OS.has_feature("mobile"):
		return vp
	var s := vp.size / screen
	return Rect2(safe.position * s, safe.size * s)


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			_touch_down(touch.index, touch.position)
		else:
			_touch_up(touch.index)
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == _pad_finger:
			_pad_pos = drag.position
			_apply_pad()


func _touch_down(index: int, pos: Vector2) -> void:
	for action: String in _buttons():
		if pos.distance_to(_buttons()[action]) <= BUTTON_RADIUS * 1.25:
			_button_fingers[index] = action
			Input.action_press(action)
			queue_redraw()
			get_viewport().set_input_as_handled()
			return
	if pos.x < get_viewport_rect().size.x * 0.4 and _pad_finger == -1:
		_pad_finger = index
		_pad_origin = pos
		_pad_pos = pos
		_apply_pad()
		get_viewport().set_input_as_handled()


func _touch_up(index: int) -> void:
	if _button_fingers.has(index):
		Input.action_release(_button_fingers[index])
		_button_fingers.erase(index)
		queue_redraw()
	elif index == _pad_finger:
		_pad_finger = -1
		Input.action_release("move_left")
		Input.action_release("move_right")
		queue_redraw()


func _apply_pad() -> void:
	var dx := clampf(_pad_pos.x - _pad_origin.x, -PAD_RADIUS, PAD_RADIUS)
	var strength := 0.0 if absf(dx) < DEAD_ZONE else absf(dx) / PAD_RADIUS
	Input.action_release("move_left")
	Input.action_release("move_right")
	if strength > 0.0:
		Input.action_press("move_right" if dx > 0.0 else "move_left", clampf(strength * 1.3, 0.0, 1.0))
	queue_redraw()


func _draw() -> void:
	var pale := Color("e8dccd")
	if _pad_finger != -1:
		draw_circle(_pad_origin, PAD_RADIUS, Color(pale, 0.08))
		draw_arc(_pad_origin, PAD_RADIUS, 0, TAU, 40, Color(pale, 0.35), 2.0)
		var knob := _pad_origin + Vector2(clampf(_pad_pos.x - _pad_origin.x, -PAD_RADIUS, PAD_RADIUS), 0)
		draw_circle(knob, 34, Color(pale, 0.3))
	else:
		var hint := Vector2(_safe_rect().position.x + 150, _safe_rect().end.y - 110)
		draw_arc(hint, PAD_RADIUS, 0, TAU, 40, Color(pale, 0.12), 2.0)
	var b := _buttons()
	var held := _button_fingers.values()
	for action: String in b:
		var c: Vector2 = b[action]
		var on := held.has(action) or Input.is_action_pressed(action)
		var fill := Color("8e1f3a", 0.6) if action == "hook" else Color(pale, 0.14)
		draw_circle(c, BUTTON_RADIUS, fill.lightened(0.25) if on else fill)
		draw_arc(c, BUTTON_RADIUS, 0, TAU, 40, Color("f3c7e0") if action == "hook" else Color(pale, 0.5), 2.5)
		match action:
			"jump":
				draw_colored_polygon(PackedVector2Array([c + Vector2(0, -22), c + Vector2(-18, 0), c + Vector2(-7, 0), c + Vector2(-7, 18), c + Vector2(7, 18), c + Vector2(7, 0), c + Vector2(18, 0)]), pale)
			"hook":
				draw_circle(c + Vector2(0, -4), 17, Color("c2335a"))
				draw_circle(c + Vector2(0, -4), 8, Color("5e0f22"))
				draw_line(c + Vector2(0, 13), c + Vector2(0, 28), Color("7a9a6a"), 3.0)
			"hand":
				for k in 4:
					draw_line(c + Vector2(-12 + k * 8, 14), c + Vector2(-12 + k * 8, -16 + absi(k - 1) * 4), pale, 4.0)
				draw_line(c + Vector2(-14, 14), c + Vector2(14, 14), pale, 4.0)
