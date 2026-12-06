class_name TouchControls
extends Control
## Engraved glass controls. All active gestures feed the original InputMap.

const BUTTON_RADIUS := 48.0
const PAD_RADIUS := 74.0
const DEAD_ZONE := 14.0
const PALE := Color("e8dccd")
const SILVER := Color("b7aecb")
var mirrored := false
var control_size := 1.0
var idle_opacity := 0.35
var spell_enabled := false
var hand_label := "Hand"
var _idle := 0.0
var _pad_finger := -1
var _pad_origin := Vector2.ZERO
var _pad_pos := Vector2.ZERO
var _button_fingers := {}

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_PAUSABLE
	get_viewport().size_changed.connect(_layout_changed)
	visibility_changed.connect(_on_visibility)

func _layout_changed() -> void:
	release_all()
	queue_redraw()

func _on_visibility() -> void:
	if not is_visible_in_tree():
		release_all()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_PAUSED:
		release_all()

func _exit_tree() -> void:
	release_all()

func configure(mirror: bool, scale_factor: float, opacity: float) -> void:
	release_all()
	mirrored = mirror
	control_size = clampf(scale_factor, 0.92, 1.2)
	idle_opacity = clampf(opacity, 0.35, 1.0)
	_idle = 0.0
	queue_redraw()

func _scale() -> float:
	return control_size * minf(1.0, minf(_safe_rect().size.x / 800.0, _safe_rect().size.y / 420.0))

func _safe_rect() -> Rect2:
	var vp := get_viewport_rect()
	if not OS.has_feature("mobile"):
		return vp
	var safe := Rect2(DisplayServer.get_display_safe_area())
	var screen := Vector2(DisplayServer.screen_get_size())
	if safe.size.x <= 0.0 or safe.size.y <= 0.0 or screen.x <= 0.0 or screen.y <= 0.0:
		return vp
	var s := vp.size / screen
	return Rect2(vp.position + safe.position * s, safe.size * s).intersection(vp)

func _buttons() -> Dictionary:
	var r := _safe_rect()
	var k := _scale()
	var br := r.end
	var result := {
		"hook": br + Vector2(-218, -78) * k,
		"jump": br + Vector2(-82, -94) * k,
		"hand": br + Vector2(-198, -214) * k,
		"spell": br + Vector2(-82, -222) * k,
	}
	if mirrored:
		for action: String in result:
			var p: Vector2 = result[action]
			result[action] = Vector2(r.position.x + r.end.x - p.x, p.y)
	return result

func _radius(action: String) -> float:
	return (58.0 if action == "hook" else BUTTON_RADIUS) * _scale()

func _process(delta: float) -> void:
	if _pad_finger != -1 or not _button_fingers.is_empty():
		_idle = 0.0
	else:
		_idle += delta
	queue_redraw()

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventScreenTouch:
		var e := event as InputEventScreenTouch
		if e.pressed and not e.canceled:
			_touch_down(e.index, e.position)
		else:
			_touch_up(e.index)
	elif event is InputEventScreenDrag:
		var e := event as InputEventScreenDrag
		if e.index == _pad_finger:
			_pad_pos = e.position
			_apply_pad()
			get_viewport().set_input_as_handled()

func _touch_down(index: int, pos: Vector2) -> void:
	if _button_fingers.has(index) or _pad_finger == index:
		return
	var buttons := _buttons()
	var best := ""
	var best_dist := INF
	for action: String in buttons:
		var d := pos.distance_to(buttons[action])
		if d <= _radius(action) and d < best_dist:
			best = action
			best_dist = d
	if not best.is_empty():
		get_viewport().set_input_as_handled()
		if not InputMap.has_action(best) or (best == "spell" and not spell_enabled):
			return
		if not _button_fingers.values().has(best):
			Input.action_press(best)
		_button_fingers[index] = best
		_idle = 0.0
		return
	var r := _safe_rect()
	var fraction := (pos.x-r.position.x) / maxf(r.size.x, 1.0)
	if r.has_point(pos) and pos.y >= r.position.y + r.size.y * 0.45 and _pad_finger == -1 and (fraction > 0.6 if mirrored else fraction < 0.4):
		_pad_finger = index
		var margin := PAD_RADIUS * _scale()
		_pad_origin = Vector2(clampf(pos.x, r.position.x + margin, r.end.x - margin), clampf(pos.y, r.position.y + margin, r.end.y - margin))
		_pad_pos = _pad_origin
		_idle = 0.0
		_apply_pad()
		get_viewport().set_input_as_handled()

func _touch_up(index: int) -> void:
	if _button_fingers.has(index):
		var action: String = _button_fingers[index]
		_button_fingers.erase(index)
		if not _button_fingers.values().has(action):
			Input.action_release(action)
	elif index == _pad_finger:
		_pad_finger = -1
		_release_move()
	queue_redraw()

func _release_move() -> void:
	for action in ["move_left", "move_right"]:
		if InputMap.has_action(action):
			Input.action_release(action)

func release_all() -> void:
	for action: String in _button_fingers.values():
		if InputMap.has_action(action):
			Input.action_release(action)
	_button_fingers.clear()
	if _pad_finger != -1:
		_release_move()
	_pad_finger = -1
	queue_redraw()

func _apply_pad() -> void:
	var k := _scale()
	var dx := clampf(_pad_pos.x - _pad_origin.x, -PAD_RADIUS * k, PAD_RADIUS * k)
	_release_move()
	if absf(dx) >= DEAD_ZONE * k:
		var action := "move_right" if dx > 0.0 else "move_left"
		if InputMap.has_action(action):
			Input.action_press(action, clampf(absf(dx) / (PAD_RADIUS * k) * 1.3, 0.0, 1.0))
	queue_redraw()

func _glass(c: Vector2, r: float, rose: bool, active: bool, a: float) -> void:
	var metal := Color("e4b7ca") if rose else SILVER
	var fill := Color("6d243c") if rose else Color("3b344a")
	draw_circle(c + Vector2(0, 3), r + 2, Color(0.03, 0.02, 0.05, a * 0.42), true, -1.0, true)
	draw_circle(c, r, Color(fill.lightened(0.18) if active else fill, a * 0.62), true, -1.0, true)
	draw_arc(c, r, 0, TAU, 64, Color(metal, a * 0.9), 2.2, true)
	draw_arc(c, r - 5, 0, TAU, 64, Color(metal, a * 0.32), 1.0, true)
	draw_arc(c, r - 9, PI * 1.1, PI * 1.85, 24, Color(PALE, a * 0.38), 2.0, true)
	for side in [-1.0, 1.0]:
		var p := c + Vector2(0, side * (r - 5))
		draw_polyline(PackedVector2Array([p+Vector2(-5,0),p+Vector2(0,-4),p+Vector2(5,0),p+Vector2(0,4),p+Vector2(-5,0)]), Color(metal, a * 0.85), 1.4, true)

func _draw() -> void:
	if not is_inside_tree():
		return
	var k := _scale()
	var a := lerpf(1.0, idle_opacity, clampf((_idle-3.0)*2.0, 0.0, 1.0))
	var r := _safe_rect()
	var origin := _pad_origin if _pad_finger != -1 else Vector2(r.end.x - 138*k if mirrored else r.position.x + 138*k, r.end.y - 115*k)
	_glass(origin, PAD_RADIUS*k, false, _pad_finger != -1, a * 0.72)
	var offset := clampf(_pad_pos.x-_pad_origin.x,-PAD_RADIUS*k*0.65,PAD_RADIUS*k*0.65) if _pad_finger != -1 else 0.0
	draw_circle(origin+Vector2(offset,0), 27*k, Color(SILVER,a*0.32), true,-1.0,true)
	var centers := _buttons()
	for action: String in centers:
		var c: Vector2 = centers[action]
		var locked := action == "spell" and (not spell_enabled or not InputMap.has_action("spell"))
		var alpha := a * (0.50 if locked else 1.0)
		_glass(c, _radius(action), action == "hook", _button_fingers.values().has(action), alpha)
		draw_set_transform(c, 0, Vector2(k,k))
		var ink := Color(PALE, alpha)
		match action:
			"hook":
				draw_line(Vector2(0,5),Vector2(0,28),Color("a69883",alpha),2,true)
				for i in 5:
					var angle := TAU*float(i)/5.0
					var p := Vector2(cos(angle),sin(angle))*9 + Vector2(0,-6)
					draw_circle(p,12,Color("9b4560",alpha),true,-1.0,true)
					draw_arc(p,10,angle,angle+PI*1.35,20,Color("e2a4b4",alpha),1.4,true)
				draw_arc(Vector2(0,-6),7,0,TAU*0.85,24,ink,1.3,true)
			"jump":
				draw_polyline(PackedVector2Array([Vector2(-17,-2),Vector2(0,-20),Vector2(17,-2)]),ink,4,true)
				draw_line(Vector2(0,-18),Vector2(0,19),ink,4,true)
			"hand":
				for i in 4:
					draw_line(Vector2(-12+i*8,9),Vector2(-12+i*8,-18+absi(i-1)*4),ink,4,true)
				draw_arc(Vector2(0,5),14,0,PI,24,ink,3,true)
				if hand_label == "Throw":
					draw_line(Vector2(17,-15),Vector2(27,-23),ink,2,true)
			"spell":
				var pts := PackedVector2Array()
				for i in 25:
					var t := PI*0.5 + PI*float(i)/24.0
					pts.append(Vector2(cos(t),sin(t))*20)
				for i in 25:
					var t := -PI*0.5 - PI*float(i)/24.0
					pts.append(Vector2(cos(t)*9,sin(t)*20))
				draw_colored_polygon(pts,ink)
				if locked:
					draw_rect(Rect2(10,11,12,10),ink,false,1.5)
					draw_arc(Vector2(16,11),4,PI,TAU,12,ink,1.5,true)
		draw_set_transform(Vector2.ZERO)
