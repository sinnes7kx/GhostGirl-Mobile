extends Node
## Native buttons retain their hitboxes and signals; only their light is animated.
## Each scene uses the same very quiet original synthesized glass note.
var _button: BaseButton
var _tween: Tween
var _light := 0.0
var _held := false
var _base_color := Color.WHITE
const HALO := preload("res://ui/moon_halo.gdshader")
var _halo: ColorRect
static var _sounds: Dictionary = {}
static var _original_sounds: Dictionary = {}
static var _shutting_down := false

## Called only by final test teardown, after all gameplay assertions.
static func begin_shutdown() -> void:
	_shutting_down = true

static func release_cached_sounds() -> void:
	_sounds.clear()
	_original_sounds.clear()
const SOURCE := preload("res://ui/menu_texture_source.gd")

static func attach(button: BaseButton) -> void:
	if not is_instance_valid(button) or button.has_node("EtherealFeedback"):
		return
	var effect := Node.new()
	effect.set_script(load("res://ui/menu_feedback.gd"))
	effect.name = "EtherealFeedback"
	button.add_child(effect)
	effect.call("bind_button",button)

func bind_button(button: BaseButton) -> void:
	_button = button
	# Empty focus style prevents duplicate rectangular borders; the shader
	# still provides visible keyboard focus as well as hover feedback.
	_button.add_theme_stylebox_override("focus",StyleBoxEmpty.new())
	_base_color = button.self_modulate
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if button.material==null:
		var light_material := ShaderMaterial.new()
		light_material.shader = preload("res://ui/portrait_button.gdshader")
		button.material = light_material
	if button.material is ShaderMaterial and (button.material as ShaderMaterial).shader==preload("res://ui/portrait_button.gdshader"):
		(button.material as ShaderMaterial).set_shader_parameter("phase_offset",float(absi(hash(str(button.name)+str(button.get_instance_id())))%1000)/1000.0)
		button.resized.connect(_resize_light)
		_resize_light()
	_halo = ColorRect.new()
	_halo.name = "MoonHalo"
	_halo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_halo.visible = false
	var moonlight := ShaderMaterial.new()
	moonlight.shader = HALO
	_halo.material = moonlight
	button.add_child(_halo,false,Node.INTERNAL_MODE_BACK)
	button.resized.connect(_resize_halo)
	_resize_halo()
	button.mouse_entered.connect(_hover_entered)
	button.mouse_exited.connect(_refresh)
	button.focus_entered.connect(_refresh)
	button.focus_exited.connect(_refresh)
	button.button_down.connect(_down)
	button.button_up.connect(_up)
	button.visibility_changed.connect(_refresh)
	_refresh()

func _hover_entered() -> void:
	if is_instance_valid(_button) and _button.is_visible_in_tree() and not _button.disabled:
		play_note(_button,"hover")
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
		target = 0.78
	_tween = _button.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	var seconds := 0.07 if _held else 0.44
	_tween.tween_method(_apply_light,_light,target,seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT if _held else Tween.EASE_IN_OUT)

func _resize_halo() -> void:
	var spread := clampf(minf(_button.size.x,_button.size.y)*0.42,12.0,34.0)
	_halo.position = -Vector2.ONE*spread
	_halo.size = _button.size+Vector2.ONE*spread*2.0
	var light := _halo.material as ShaderMaterial
	light.set_shader_parameter("extent",_halo.size)
	light.set_shader_parameter("spread",spread)

func _resize_light() -> void:
	if is_instance_valid(_button) and _button.material is ShaderMaterial:
		(_button.material as ShaderMaterial).set_shader_parameter("button_size",_button.size)

func _apply_light(value: float) -> void:
	_light = value
	if not is_instance_valid(_button):
		return
	if is_instance_valid(_halo):
		_halo.visible = value>0.004
		(_halo.material as ShaderMaterial).set_shader_parameter("highlight",value)
	if _button.material is ShaderMaterial and (_button.material as ShaderMaterial).shader==preload("res://ui/portrait_button.gdshader"):
		(_button.material as ShaderMaterial).set_shader_parameter("highlight",value)
	else:
		_button.self_modulate = _base_color * Color(1.0+value*0.18,1.0+value*0.08,1.0+value*0.16,1.0)

static func sound_for(kind: String) -> AudioStream:
	if _sounds.has(kind):
		return _sounds[kind] as AudioStream
	var stream: AudioStream
	if kind!="hover":
		stream = SOURCE.menu_sound(kind)
	_original_sounds[kind] = stream!=null
	if stream==null:
		stream = _glass_note(kind)
	_sounds[kind] = stream
	return stream

static func play_note(origin: Node, kind: String = "confirm") -> void:
	if _shutting_down or not origin.is_inside_tree():
		return
	var owner_node := origin.get_tree().root.get_node_or_null("Controls")
	if owner_node==null:
		return
	var selected := sound_for(kind)
	var channel := "MenuVeilSound" if kind=="veil" else ("MenuHoverNote" if kind=="hover" else "MenuGlassNote")
	var player := owner_node.get_node_or_null(channel) as AudioStreamPlayer
	if player==null:
		player = AudioStreamPlayer.new()
		player.name = channel
		player.process_mode = Node.PROCESS_MODE_ALWAYS
		player.bus = &"SFX"
		player.max_polyphony = 1
		owner_node.add_child(player)
	var now := Time.get_ticks_msec()
	var cooldown := 220 if kind=="veil" else (250 if kind=="hover" else 85)
	if now-int(player.get_meta("last_note",-1000))<cooldown:
		return
	player.set_meta("last_note",now)
	player.stream = selected
	if bool(_original_sounds.get(kind,false)):
		player.volume_db = -22.0 if kind=="veil" else (-18.0 if kind=="option" else -14.0)
	else:
		player.volume_db = -35.0 if kind=="hover" else (-30.0 if kind=="veil" else -24.0)
	player.play()

## Original short bell-like tones, smooth envelopes and no sharp click.
## The hover is intentionally quieter than a confirmation.
static func _glass_note(kind: String = "confirm") -> AudioStreamWAV:
	var rate := 48000
	var seconds := 0.16 if kind=="hover" else (0.38 if kind=="veil" else 0.28)
	var count := int(rate*seconds)
	var pcm := PackedByteArray()
	pcm.resize(count*2)
	var root := 880.0 if kind=="hover" else (523.25 if kind=="option" else 659.25)
	for i in count:
		var t := float(i)/float(rate)
		var u := t/seconds
		var attack := smoothstep(0.0,0.012 if kind!="veil" else 0.065,t)
		var release := 1.0-smoothstep(0.55,1.0,u)
		var env := attack*release*exp(-t*(16.0 if kind=="hover" else 9.0))
		var wave := sin(TAU*root*t)*0.46+sin(TAU*root*1.5*t)*0.20+sin(TAU*root*2.01*t)*0.08
		if kind=="veil":
			wave = sin(TAU*(root*0.5*t+180.0*t*t))*0.28+sin(TAU*(root*t+90.0*t*t))*0.15
		pcm.encode_s16(i*2,roundi(clampf(wave*env,-1.0,1.0)*32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.stereo = false
	stream.data = pcm
	return stream
