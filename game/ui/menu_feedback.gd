extends Node
## Native buttons retain their hitboxes and signals; only their light is animated.
## Each scene uses the same very quiet original synthesized glass note.
var _button: BaseButton
var _tween: Tween
var _light := 0.0
var _held := false
var _base_color := Color.WHITE
static var _sounds: Dictionary = {}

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
	if button.material==null and button is Button and not button is CheckButton:
		var light_material := ShaderMaterial.new()
		light_material.shader = preload("res://ui/portrait_button.gdshader")
		button.material = light_material
	if button.material is ShaderMaterial and (button.material as ShaderMaterial).shader==preload("res://ui/portrait_button.gdshader"):
		(button.material as ShaderMaterial).set_shader_parameter("phase_offset",float(absi(hash(str(button.name)+str(button.get_instance_id())))%1000)/1000.0)
		button.resized.connect(_resize_light)
		_resize_light()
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
	play_note(_button,"option" if _button is OptionButton or _button.toggle_mode else "confirm")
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

func _resize_light() -> void:
	if is_instance_valid(_button) and _button.material is ShaderMaterial:
		(_button.material as ShaderMaterial).set_shader_parameter("button_size",_button.size)

func _apply_light(value: float) -> void:
	_light = value
	if not is_instance_valid(_button):
		return
	if _button.material is ShaderMaterial and (_button.material as ShaderMaterial).shader==preload("res://ui/portrait_button.gdshader"):
		(_button.material as ShaderMaterial).set_shader_parameter("highlight",value)
	else:
		_button.self_modulate = _base_color * Color(1.0+value*0.27,1.0+value*0.12,1.0+value*0.25,1.0)

static func play_note(origin: Node, kind: String = "confirm") -> void:
	if not origin.is_inside_tree():
		return
	var owner_node := origin.get_tree().root.get_node_or_null("Controls")
	if owner_node==null:
		return
	if not _sounds.has(kind):
		var path := "res://audio/menu/menu_"+kind+".wav"
		var stream: AudioStream = load(path) as AudioStream if ResourceLoader.exists(path) else null
		if stream==null and kind!="veil":
			stream = _glass_note()
		_sounds[kind] = stream
	var selected := _sounds[kind] as AudioStream
	if selected==null:
		return
	var channel := "MenuVeilSound" if kind=="veil" else "MenuGlassNote"
	var player := owner_node.get_node_or_null(channel) as AudioStreamPlayer
	if player==null:
		player = AudioStreamPlayer.new()
		player.name = channel
		player.process_mode = Node.PROCESS_MODE_ALWAYS
		player.bus = &"SFX"
		player.max_polyphony = 1
		owner_node.add_child(player)
	var now := Time.get_ticks_msec()
	if now-int(player.get_meta("last_note",-1000)) < (220 if kind=="veil" else 85):
		return
	player.set_meta("last_note",now)
	player.stream = selected
	player.volume_db = -22.0 if kind=="veil" else (-18.0 if kind=="option" else -14.0)
	if not ResourceLoader.exists("res://audio/menu/menu_"+kind+".wav"):
		player.volume_db = -25.0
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
