extends Node2D
## Six reusable spatial voices. Imported clips are loaded only after editor import.
## No gameplay timing, global RNG, or per-frame audio allocations.
const LOCAL_LAUNCH := "res://audio/hook_launch_rope.wav"
const NAMES := ["windup", "launch", "latch", "pull", "release", "tension"]
const VOLUMES := [-25.0, -18.0, -11.0, -15.0, -20.0, -31.0]
const TAKES := {"latch": 3}       ## hook_latch_2.wav, ...: no two clashes ring alike
@export var gain_db := 0.0
var _voices: Dictionary = {}
var _takes: Dictionary = {}
var _serial := 0
const RUSTLE := "res://audio/feedback_chain_loop.wav"
const RUSTLE_LOUD := -15.0
var _chain := AudioStreamPlayer2D.new()
var _rustle := 0.0

func _ready() -> void:
	_chain.name = "ChainRustle"
	_chain.bus = &"SFX"
	_chain.max_distance = 1200.0
	_chain.top_level = true
	_chain.tree_exiting.connect(_chain.stop)
	add_child(_chain)
	if ResourceLoader.exists(RUSTLE):
		var wave := (load(RUSTLE) as AudioStreamWAV).duplicate() as AudioStreamWAV
		wave.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wave.loop_end = roundi(wave.get_length() * wave.mix_rate)
		_chain.stream = wave
	for i in NAMES.size():
		var voice := AudioStreamPlayer2D.new()
		voice.bus = &"SFX"
		voice.stream = load("res://audio/hook_" + NAMES[i] + ".wav") as AudioStream
		voice.volume_db = VOLUMES[i]+gain_db
		# Optional locally licensed replacement; retain the shipped cue by default.
		if NAMES[i]=="launch" and ResourceLoader.exists(LOCAL_LAUNCH,"AudioStream"):
			var replacement := load(LOCAL_LAUNCH) as AudioStreamWAV
			if replacement!=null and replacement.get_length()>0.0:
				voice.stream = replacement
				voice.volume_db += 5.0
		voice.max_distance = 1200.0
		voice.attenuation = 0.6
		voice.top_level = true
		# Stop while the voice is still in the tree, before Godot pauses/removes it.
		voice.tree_exiting.connect(voice.stop)
		add_child(voice)
		_voices[NAMES[i]] = voice
		_takes[NAMES[i]] = [voice.stream]
		for k in range(2, int(TAKES.get(NAMES[i], 1)) + 1):
			var path := "res://audio/hook_%s_%d.wav" % [NAMES[i], k]
			if ResourceLoader.exists(path):
				_takes[NAMES[i]].append(load(path))

func cue(kind: String, origin: Vector2) -> void:
	var voice := _voices.get(kind) as AudioStreamPlayer2D
	if voice == null or voice.stream == null:
		return
	_serial += 1
	voice.stream = _takes[kind][_serial % (_takes[kind] as Array).size()]
	voice.global_position = origin
	voice.pitch_scale = 0.96 + float(_serial % 5) * 0.02
	voice.play()

## The chain itself: a silver rustle for as long as it moves, louder and brighter the
## faster it goes. Call it every tick; 0 lets it die away.
func rustle(amount: float, origin: Vector2, delta: float) -> void:
	_rustle = move_toward(_rustle, clampf(amount, 0.0, 1.0), delta * (9.0 if amount > _rustle else 3.5))
	if _rustle <= 0.004:
		if _chain.playing:
			_chain.stop()
		return
	_chain.global_position = origin
	_chain.volume_db = RUSTLE_LOUD + gain_db + linear_to_db(_rustle)
	_chain.pitch_scale = 0.86 + 0.30 * _rustle
	if not _chain.playing:
		_chain.play()

func stop_all() -> void:
	_rustle = 0.0
	_chain.stop()
	for voice: AudioStreamPlayer2D in _voices.values():
		voice.stop()


func _exit_tree() -> void:
	# Explicitly release imported streams when the room is destroyed or the game exits.
	for voice: AudioStreamPlayer2D in _voices.values():
		if is_instance_valid(voice):
			voice.stop()
			voice.stream = null
	_chain.stream = null
	_voices.clear()
	_takes.clear()
