extends Node2D
## Bells of a far tower, slow and never regular: one stroke, sometimes an answer, then a long quiet.
const BELLS := ["res://audio/ambient_bell.wav", "res://audio/ambient_bell_2.wav", "res://audio/ambient_bell_3.wav"]
@export var quiet := Vector2(11.0, 26.0)      ## seconds between two calls, shortest and longest
@export_range(-60.0, 0.0, 0.5) var loudness := -23.0
var _wait := 4.0
var _answers := 0
var _last := -1
var _voices: Array[AudioStreamPlayer] = []

func _ready() -> void:
	for i in 2:
		var voice := AudioStreamPlayer.new()
		voice.bus = &"SFX"
		add_child(voice)
		_voices.append(voice)

func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_ring()
	if _answers > 0:
		_answers -= 1
		_wait = randf_range(2.6, 4.2)
	else:
		_answers = 1 if randf() < 0.45 else 0
		_wait = randf_range(quiet.x, quiet.y) if _answers == 0 else randf_range(3.0, 4.6)

func _ring() -> void:
	var next := (_last + randi_range(1, BELLS.size() - 1)) % BELLS.size() if _last >= 0 else 0
	_last = next
	var voice := _voices[0] if not _voices[0].playing else _voices[1]
	voice.stream = load(BELLS[next]) as AudioStream
	voice.volume_db = loudness + randf_range(-5.0, 0.0)
	voice.pitch_scale = randf_range(0.985, 1.01)
	voice.play()

func _exit_tree() -> void:
	for voice in _voices:
		voice.stop()
		voice.stream = null
