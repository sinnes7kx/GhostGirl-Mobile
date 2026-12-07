extends Node
## Native buttons retain their hitboxes and signals; only their light is animated.
## Each scene uses the same very quiet original synthesized glass note.
var _button: BaseButton
var _tween: Tween
var _light := 0.0
var _held := false
var _base_color := Color.WHITE

static func attach(button: BaseButton) -> void:
	if button.has_node("EtherealFeedback"):
		return
	var effect := Node.new()
	effect.set_script(load("res://ui/menu_feedback.gd"))
	effect.name = "EtherealFeedback"
	button.add_child(effect)
	effect.call("bind_button",button)

func bind_button(button: BaseButton) -> void:
	_button = button
	_base_color = button.self_modulate
	button.mouse_entered.connect(_refresh)
	button.mouse_exited.connect(_refresh)
	button.focus_entered.connect(_refresh)
	button.focus_exited.connect(_refresh)
	button.button_down.connect(_down)
	button.button_up.connect(_up)
	button.visibility_changed.connect(_refresh)
	_refresh()

func _down() -> void:
	if _button.disabled:
		return
	_held = true
	play_note(_button)
	_refresh()

func _up() -> void:
	_held = false
	_refresh()

func _refresh() -> void:
	if not is_instance_valid(_button) or not _button.is_inside_tree():
		return
	if _tween != null and _tween.is_valid():
		_tween.kill()
	if not _button.is_visible_in_tree() or _button.disabled:
		_held = false
		_apply_light(0.0)
		return
	var target := 0.0
	if _held:
		target = 0.90
	elif _button.is_hovered() or _button.has_focus():
		target = 0.48
	_tween = _button.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_tween.tween_method(_apply_light,_light,target,0.09 if _held else 0.24).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func _apply_light(value: float) -> void:
	_light = value
	if not is_instance_valid(_button):
		return
	if _button is TextureButton and _button.material is ShaderMaterial:
		(_button.material as ShaderMaterial).set_shader_parameter("highlight",value)
	else:
		_button.self_modulate = _base_color * Color(1.0+value*0.27,1.0+value*0.12,1.0+value*0.25,1.0)

static func play_note(origin: Node) -> void:
	if not origin.is_inside_tree():
		return
	var owner_node := origin.get_tree().root.get_node_or_null("Controls")
	if owner_node == null:
		return
	var player := owner_node.get_node_or_null("MenuGlassNote") as AudioStreamPlayer
	if player == null:
		player = AudioStreamPlayer.new()
		player.name = "MenuGlassNote"
		player.process_mode = Node.PROCESS_MODE_ALWAYS
		player.bus = &"SFX"
		player.volume_db = -25.0
		player.max_polyphony = 2
		player.stream = _glass_note()
		owner_node.add_child(player)
	var now := Time.get_ticks_msec()
	if now-int(player.get_meta("last_note",-1000)) < 75:
		return
	player.set_meta("last_note",now)
	player.play()

static func _glass_note() -> AudioStreamWAV:
	var rate := 22050
	var count := int(rate*0.22)
	var pcm := PackedByteArray()
	pcm.resize(count*2)
	for i in count:
		var t := float(i)/float(rate)
		var env := minf(1.0,t/0.009)*exp(-t*18.0)*maxf(0.0,1.0-t/0.22)
		var wave := sin(TAU*659.25*t)*0.46+sin(TAU*987.77*t)*0.20+sin(TAU*1318.5*t)*0.09
		pcm.encode_s16(i*2,roundi(wave*env*32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.stereo = false
	stream.data = pcm
	return stream
