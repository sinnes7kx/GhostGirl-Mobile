class_name TouchControls
extends Control
## Engraved glass controls. All active gestures feed the original InputMap.

signal hand_gesture_canceled

const BUTTON_RADIUS := 48.0
const PAD_RADIUS := 74.0
const DEAD_ZONE := 14.0
const ART := "res://art/ui/"
var _art_nodes: Dictionary = {}
var _pad_art: TextureRect
var _knob_art: TextureRect
var _context: Label
var mirrored := false
var control_size := 1.0
var idle_opacity := 0.35
var spell_enabled := false
var spell_action := "spell"
var hand_label := "Hand"
var _idle := 0.0
var _pad_finger := -1
var _pad_origin := Vector2.ZERO
var _pad_touch_origin := Vector2.ZERO
var _pad_pos := Vector2.ZERO
var _button_fingers := {}
var _art_dirty := true
var _last_opacity := -1.0
var _last_safe_rect := Rect2()
var _last_spell_enabled := false
var _last_hand_label := ""
## Springy press feedback: art dips on touch and overshoots on release.
## Visual only; hit areas are computed from layout, never from art scale.
const PRESS_SCALE := 0.86
const SPRING_STIFFNESS := 700.0
const SPRING_DAMPING := 18.0
var _spring_value := {}
var _spring_velocity := {}
var _spring_target := {}

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_PAUSABLE
	get_viewport().size_changed.connect(_layout_changed)
	visibility_changed.connect(_on_visibility)
	_pad_art = _make_art("pad")
	_knob_art = _make_art("knob")
	for action in ["hook", "jump", "hand", "spell"]:
		_art_nodes[action] = _make_art(action)
	_context = Label.new()
	_context.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_context.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_context.add_theme_font_size_override("font_size", 14)
	_context.add_theme_color_override("font_color", Color("e9dfed"))
	_context.add_theme_color_override("font_shadow_color", Color(0.05, 0.03, 0.07, 0.9))
	_context.add_theme_constant_override("shadow_offset_y", 2)
	add_child(_context)
	_context.hide()
	_refresh_art()

func _layout_changed() -> void:
	release_all()
	_art_dirty = true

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
	_art_dirty = true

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
	var clipped := Rect2(vp.position + safe.position * s, safe.size * s).intersection(vp)
	return clipped if clipped.has_area() else vp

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
	return (53.0 if action == "hook" else BUTTON_RADIUS) * _scale()

func _process(delta: float) -> void:
	if _pad_finger != -1 or not _button_fingers.is_empty():
		_idle = 0.0
	else:
		_idle += delta
	var opacity := lerpf(1.0, idle_opacity, clampf((_idle-3.0)*2.0, 0.0, 1.0))
	_step_springs(delta)
	var safe := _safe_rect()
	if _art_dirty or opacity != _last_opacity or safe != _last_safe_rect or spell_enabled != _last_spell_enabled or hand_label != _last_hand_label:
		_refresh_art()
		_art_dirty = false
		_last_opacity = opacity
		_last_safe_rect = safe
		_last_spell_enabled = spell_enabled
		_last_hand_label = hand_label

func _step_springs(delta: float) -> void:
	var step := minf(delta, 1.0/30.0)
	for rect: Variant in _spring_target:
		if not is_instance_valid(rect):
			continue
		var x := float(_spring_value.get(rect, 1.0))
		var v := float(_spring_velocity.get(rect, 0.0))
		var target := float(_spring_target[rect])
		if absf(x-target) < 0.001 and absf(v) < 0.01:
			continue
		v += ((target-x)*SPRING_STIFFNESS - v*SPRING_DAMPING) * step
		x += v * step
		_spring_value[rect] = x
		_spring_velocity[rect] = v
		(rect as TextureRect).scale = Vector2.ONE * x

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or (is_instance_valid(Controls.scene_veil) and Controls.scene_veil.active):
		return
	if event is InputEventScreenTouch:
		var e := event as InputEventScreenTouch
		if e.pressed and not e.canceled:
			_touch_down(e.index, e.position)
		else:
			_touch_up(e.index, e.canceled)
	elif event is InputEventScreenDrag:
		var e := event as InputEventScreenDrag
		if e.index == _pad_finger:
			# Keep gesture displacement independent of the clamped visual center.
			_pad_pos = _pad_origin + (e.position - _pad_touch_origin)
			_apply_pad()
			get_viewport().set_input_as_handled()
		elif _button_fingers.has(e.index):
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
		var input_action := spell_action if best == "spell" else best
		if not InputMap.has_action(input_action) or (best == "spell" and not spell_enabled):
			return
		if not _button_fingers.values().has(best):
			Input.action_press(input_action)
		_button_fingers[index] = best
		_art_dirty = true
		_idle = 0.0
		return
	var r := _safe_rect()
	var fraction := (pos.x-r.position.x) / maxf(r.size.x, 1.0)
	if r.has_point(pos) and pos.y >= r.position.y + r.size.y * 0.45 and _pad_finger == -1 and (fraction > 0.6 if mirrored else fraction < 0.4):
		_pad_finger = index
		_pad_touch_origin = pos
		var margin := PAD_RADIUS * _scale()
		_pad_origin = Vector2(clampf(pos.x, r.position.x + margin, r.end.x - margin), clampf(pos.y, r.position.y + margin, r.end.y - margin))
		_pad_pos = _pad_origin
		_idle = 0.0
		_apply_pad()
		get_viewport().set_input_as_handled()

func _touch_up(index: int, canceled: bool = false) -> void:
	if _button_fingers.has(index):
		var action: String = _button_fingers[index]
		_button_fingers.erase(index)
		if not _button_fingers.values().has(action):
			if canceled and action == "hand":
				hand_gesture_canceled.emit()
			Input.action_release(spell_action if action == "spell" else action)
		get_viewport().set_input_as_handled()
	elif index == _pad_finger:
		_pad_finger = -1
		_release_move()
		get_viewport().set_input_as_handled()
	_art_dirty = true

func _release_move() -> void:
	Controls.hook_pad_aim = Vector2.ZERO
	Controls.hook_pad_active = false
	for action in ["move_left", "move_right"]:
		if InputMap.has_action(action):
			Input.action_release(action)

func release_all() -> void:
	if _button_fingers.values().has("hand"):
		hand_gesture_canceled.emit()
	for action: String in _button_fingers.values():
		var input_action := spell_action if action == "spell" else action
		if InputMap.has_action(input_action):
			Input.action_release(input_action)
	_button_fingers.clear()
	if _pad_finger != -1:
		_release_move()
	_pad_finger = -1
	_art_dirty = true

func _apply_pad() -> void:
	var k := _scale()
	var displacement := (_pad_pos - _pad_origin).limit_length(PAD_RADIUS*k)
	var dx := displacement.x
	_release_move()
	Controls.hook_pad_active = _pad_finger != -1
	Controls.hook_pad_aim = displacement.normalized() if displacement.length()>=DEAD_ZONE*k else Vector2.ZERO
	if absf(dx) >= DEAD_ZONE * k:
		var action := "move_right" if dx > 0.0 else "move_left"
		if InputMap.has_action(action):
			Input.action_press(action, clampf(absf(dx) / (PAD_RADIUS * k) * 1.3, 0.0, 1.0))
	_art_dirty = true

# The renderer uses authored PNG textures, never procedural UI geometry.
func _make_art(name_of_texture: String) -> TextureRect:
	var rect := TextureRect.new()
	rect.texture = load(ART + name_of_texture + ".png") as Texture2D
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rect)
	return rect

func _place_art(rect: TextureRect, center: Vector2, radius: float, opacity: float, active: bool = false) -> void:
	rect.size = Vector2.ONE * radius * 2.0
	rect.position = center - rect.size * 0.5
	rect.modulate = Color(1.18, 1.10, 1.18, opacity) if active else Color(1.0, 1.0, 1.0, opacity)
	_spring_target[rect] = PRESS_SCALE if active else 1.0
	if not _spring_value.has(rect):
		_spring_value[rect] = 1.0
		_spring_velocity[rect] = 0.0
	rect.scale = Vector2.ONE * float(_spring_value[rect])
	rect.pivot_offset = rect.size * 0.5

func _refresh_art() -> void:
	if not is_instance_valid(_pad_art):
		return
	var k := _scale()
	var a := lerpf(1.0, idle_opacity, clampf((_idle-3.0)*2.0, 0.0, 1.0))
	var r := _safe_rect()
	var origin := _pad_origin if _pad_finger != -1 else Vector2(r.end.x - 138*k if mirrored else r.position.x + 138*k, r.end.y - 115*k)
	_place_art(_pad_art, origin, PAD_RADIUS*k, a * 0.60, _pad_finger != -1)
	var offset := (_pad_pos-_pad_origin).limit_length(PAD_RADIUS*k*0.65) if _pad_finger != -1 else Vector2.ZERO
	_place_art(_knob_art, origin+offset, 27*k, a * 0.86, _pad_finger != -1)
	var centers := _buttons()
	for action: String in centers:
		var locked := action == "spell" and (not spell_enabled or not InputMap.has_action(spell_action))
		_place_art(_art_nodes[action] as TextureRect, centers[action], _radius(action), a * (0.42 if locked else 0.88), _button_fingers.values().has(action))
	# No instructional words during play. Illuminate the painted hand instead.
	if hand_label == "Throw" and not _button_fingers.values().has("hand"):
		(_art_nodes["hand"] as TextureRect).modulate = Color(1.25,1.12,1.30,a)
	_context.text = ""
	_context.size = Vector2(90*k, 22*k)
	_context.position = (centers["hand"] as Vector2) + Vector2(-45*k, 49*k)
	_context.modulate.a = a
