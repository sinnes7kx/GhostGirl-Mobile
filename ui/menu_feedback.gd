extends Node
## Native buttons retain their hitboxes and signals; a click gives one short flash of light.
## Nothing stays lit: not at rest, not under the pointer and not on the button in focus.
## Each scene uses the same very quiet original synthesized glass note.
var _button: BaseButton
var _tween: Tween
var _light := 0.0
var _base_color := Color.WHITE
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
	# No border of any kind around the button in focus.
	_button.add_theme_stylebox_override("focus",StyleBoxEmpty.new())
	_base_color = button.self_modulate
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if button.material==null:
		var light_material := ShaderMaterial.new()
		light_material.shader = preload("res://ui/portrait_button.gdshader")
		button.material = light_material
	if button.material is ShaderMaterial and (button.material as ShaderMaterial).shader==preload("res://ui/portrait_button.gdshader"):
		button.resized.connect(_resize_light)
		_resize_light()
	button.mouse_entered.connect(_hover_entered)
	button.button_down.connect(_down)
	button.visibility_changed.connect(_go_dark)
	_go_dark()

func _hover_entered() -> void:
	if is_instance_valid(_button) and _button.is_visible_in_tree() and not _button.disabled:
		play_note(_button,"hover")

func _down() -> void:
	if _button.disabled:
		return
	play_note(_button,"option" if _button is OptionButton or _button.toggle_mode else "confirm")
	_flash()

## Up at once, gone in a third of a second, however long the finger stays down.
func _flash() -> void:
	_go_dark()
	_tween = _button.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_tween.tween_method(_apply_light,_light,1.0,0.05).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_tween.tween_method(_apply_light,1.0,0.0,0.28).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

func _go_dark() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_apply_light(0.0)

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
