extends Node2D
## Six reusable spatial voices. Imported clips are loaded only after editor import.
## No gameplay timing, global RNG, or per-frame audio allocations.
const LOCAL_LAUNCH := "res://audio/hook_launch_rope.wav"
const NAMES := ["windup", "launch", "latch", "pull", "release", "tension"]
const VOLUMES := [-20.0, -17.0, -15.0, -18.0, -18.0, -25.0]
@export var gain_db := 0.0
var _voices: Dictionary = {}
var _serial := 0

func _ready() -> void:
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

func cue(kind: String, origin: Vector2) -> void:
	var voice := _voices.get(kind) as AudioStreamPlayer2D
	if voice == null or voice.stream == null:
		return
	_serial += 1
	voice.global_position = origin
	voice.pitch_scale = 0.96 + float(_serial % 5) * 0.02
	voice.play()

func stop_all() -> void:
	for voice: AudioStreamPlayer2D in _voices.values():
		voice.stop()


func _exit_tree() -> void:
	# Explicitly release imported streams when the room is destroyed or the game exits.
	for voice: AudioStreamPlayer2D in _voices.values():
		if is_instance_valid(voice):
			voice.stop()
			voice.stream = null
	_voices.clear()
