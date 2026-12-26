extends AudioStreamPlayer2D
## The running noise of something that travels: starts with a jolt, hums while it moves, and
## lands with a knock. Ask `moving` every frame; it only acts when the answer changes.
const LOOP := "res://audio/feedback_lift_loop.wav"
const LOUD := -20.0
const QUIET := -60.0
var _on := false
var _level := QUIET

static func ride(host: Node2D) -> Node:
	var sound := (load("res://effects/moving_sound.gd") as GDScript).new() as AudioStreamPlayer2D
	sound.name = "MovingSound"
	host.add_child(sound)
	return sound

func _ready() -> void:
	bus = &"SFX"
	max_distance = 1300.0
	attenuation = 0.7
	var wave := (load(LOOP) as AudioStreamWAV).duplicate() as AudioStreamWAV
	wave.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wave.loop_end = roundi(wave.get_length() * wave.mix_rate)
	stream = wave
	tree_exiting.connect(stop)
	set_process(false)

func moving(yes: bool, speed: float = 1.0) -> void:
	pitch_scale = clampf(0.82 + 0.22 * speed, 0.7, 1.2)
	if yes == _on:
		return
	_on = yes
	GameplayFeedback.play_at(get_parent(), "lift_start" if yes else "lift_stop", global_position, 1.0, false)
	if yes and not playing:
		play()
	set_process(true)

func _process(delta: float) -> void:
	_level = move_toward(_level, LOUD if _on else QUIET, delta * (160.0 if _on else 220.0))
	volume_db = _level
	if not _on and _level <= QUIET:
		stop()
		set_process(false)

func _exit_tree() -> void:
	stream = null
