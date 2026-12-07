extends CanvasLayer
## Persistent screen veil: survives scene replacement and runs while paused.
## Freeze the outgoing level, reject repeated requests and reveal the new
## scene only after it is ready. No crossfade of two live physics worlds.
const OUT := 0.48
const IN := 0.55
var active := false
var _veil: ColorRect

func _ready() -> void:
	layer = 120
	process_mode = Node.PROCESS_MODE_ALWAYS
	_veil = ColorRect.new()
	_veil.name = "SceneVeil"
	_veil.color = Color("100d17")
	add_child(_veil)
	_veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_veil.mouse_filter = Control.MOUSE_FILTER_STOP
	_veil.modulate.a = 0.0
	_veil.hide()
	set_process_input(false)

func go(path: String, fade_out: float = OUT, fade_in: float = IN) -> bool:
	if active or path.is_empty() or not ResourceLoader.exists(path,"PackedScene"):
		return false
	active = true
	_travel.call_deferred(path,maxf(0.0,fade_out),maxf(0.0,fade_in))
	return true

func restart() -> bool:
	var scene := get_tree().current_scene
	return scene!=null and go(scene.scene_file_path)

func _input(_event: InputEvent) -> void:
	if active:
		get_viewport().set_input_as_handled()

func _fade(alpha: float,seconds: float) -> void:
	if seconds<=0.0:
		_veil.modulate.a = alpha
		return
	var motion := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	motion.tween_property(_veil,"modulate:a",alpha,seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await motion.finished

func _travel(path: String,fade_out: float,fade_in: float) -> void:
	var tree := get_tree()
	var was_paused := tree.paused
	tree.paused = true
	set_process_input(true)
	_veil.show()
	_veil.modulate.a = 0.0
	await _fade(1.0,fade_out)
	var error := tree.change_scene_to_file(path)
	if error==OK:
		await tree.scene_changed
		await _fade(0.0,fade_in)
		tree.paused = false
	else:
		await _fade(0.0,fade_in)
		tree.paused = was_paused
	_veil.hide()
	set_process_input(false)
	active = false
