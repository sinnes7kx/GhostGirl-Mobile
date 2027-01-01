class_name GameplayFeedback
extends Node2D
## Player-owned spatial voice pool: bounded, no persistent autoload resources.
const Burst = preload("res://effects/feedback_burst.gd")
const LEVELS := {"toll":-11.0,"tock":-16.0,"spell_charge":-23.0,"spell_launch":-18.0,"spell_hit":-16.5,"spell_miss":-24.0,"plate":-17.0,"plate_release":-20.0,"gate":-16.0,"gate_ready":-18.0,"bridge":-21.0,"support":-19.0,"land":-22.0,"crate":-15.0,"throw":-18.0,"pickup":-19.0,"success":-15.0,"collect":-16.0,"secret":-17.0,"record":-14.0,"shortcut":-14.0,"start":-20.0,"death":-17.0,"reform":-22.0,"swing":-19.0,"creak":-27.0,"chain":-21.0,"lift_start":-18.0,"lift_stop":-18.0,"bounce":-17.0,"launcher":-14.0,"launcher_arm":-22.0,"crumble":-17.0,"portal":-18.0,"portal_in":-19.0,"portal_out":-17.0,"step_a":-36.0,"step_b":-36.5,"jump":-24.0}
const STREAM_ALIAS := {}   ## kinds that borrow the sample of another
## More takes of what is heard most (feedback_<kind>_2.wav, ...), played in turn.
const TAKES := {"tock":2,"step_a":3,"step_b":3,"land":3,"crate":3,"throw":3,"pickup":2,"jump":2,"swing":3,"creak":2,"chain":3}
const VOICES := 8
const MAX_BURSTS := 12
@export var gain_db := 0.0
@export var particles_enabled := true
var _voices: Array[AudioStreamPlayer2D] = []
var _streams: Dictionary = {}
var _serial := 0
var _bursts: Array[Node2D] = []

func _ready() -> void:
	for i in VOICES:
		var voice := AudioStreamPlayer2D.new()
		voice.bus = &"SFX"
		voice.top_level = true
		voice.max_distance = 1450.0
		voice.attenuation = 0.7
		voice.tree_exiting.connect(voice.stop)
		add_child(voice)
		_voices.append(voice)

## For the moments that outlive a room (finishing it, a record): not placed in the world,
## and still ringing while the next room is being loaded.
static func play_over(tree: SceneTree,kind: String,delay: float = 0.0) -> void:
	if tree==null or not LEVELS.has(kind):
		return
	var voice := AudioStreamPlayer.new()
	voice.bus = &"SFX"
	voice.process_mode = Node.PROCESS_MODE_ALWAYS
	voice.stream = cue_stream(kind)
	voice.volume_db = float(LEVELS[kind])
	voice.finished.connect(voice.queue_free)
	tree.root.add_child(voice)
	if delay>0.0:
		tree.create_timer(delay).timeout.connect(func() -> void:
			if is_instance_valid(voice):
				voice.play())
	else:
		voice.play()

static func play_at(source: Node,kind: String,origin: Vector2,strength: float = 1.0,visual: bool = true) -> void:
	# Player, room, and direct room children share one bank. Fixture players
	# need not have the literal name Player.
	var bank := source.get_node_or_null("GameplayFeedback") as GameplayFeedback
	if bank == null:
		for child in source.get_children():
			bank = child.get_node_or_null("GameplayFeedback") as GameplayFeedback
			if bank != null:
				break
	if bank == null and source.get_parent()!=null:
		for sibling in source.get_parent().get_children():
			bank = sibling.get_node_or_null("GameplayFeedback") as GameplayFeedback
			if bank != null:
				break
	if is_instance_valid(bank):
		bank.trigger(kind,origin,strength,visual)

static func cue_stream(kind: String) -> AudioStream:
	if kind in ["plate","plate_release"]:
		return preload("res://effects/plate_audio.gd").make(kind=="plate")
	var file: String = STREAM_ALIAS.get(kind,kind)
	return load("res://audio/feedback_"+file+".wav") as AudioStream

func trigger(kind: String,origin: Vector2,strength: float = 1.0,visual: bool = true) -> void:
	if not LEVELS.has(kind) or _voices.is_empty():
		return
	if not _streams.has(kind):
		var takes: Array[AudioStream] = [cue_stream(kind)]
		for i in range(2,int(TAKES.get(kind,1))+1):
			var path := "res://audio/feedback_%s_%d.wav" % [kind,i]
			if ResourceLoader.exists(path):
				takes.append(load(path) as AudioStream)
		_streams[kind] = takes
	var stream := (_streams[kind] as Array)[_serial % (_streams[kind] as Array).size()] as AudioStream
	if stream == null:
		return
	var slot := _serial % VOICES
	for i in VOICES:
		if not _voices[i].playing:
			slot = i
			break
	_serial += 1
	var voice := _voices[slot]
	voice.stop()
	voice.stream = stream
	voice.global_position = origin
	voice.volume_db = float(LEVELS[kind])+gain_db+linear_to_db(clampf(strength,0.2,1.0))
	voice.pitch_scale = pitch_for(kind,strength,_serial)
	voice.play()
	if visual and particles_enabled:
		for i in range(_bursts.size()-1,-1,-1):
			if not is_instance_valid(_bursts[i]):
				_bursts.remove_at(i)
		if _bursts.size()>=MAX_BURSTS:
			var oldest := _bursts.pop_front() as Node2D
			oldest.queue_free()
		var burst := Burst.new()
		burst.kind = kind
		burst.strength = strength
		burst.top_level = true
		burst.z_index = 5
		burst.position = origin  # top-level, so this is where it is in the world
		add_child(burst)
		_bursts.append(burst)

## Deterministic per-kind variation: footsteps and contacts never sound like
## the same sample twice in a row, heavier impacts sit lower.
const PITCH_SPREAD := {"step_a":0.07,"step_b":0.07,"land":0.05,"pickup":0.05,"throw":0.05,"crate":0.06,"jump":0.05,"plate":0.03,"spell_launch":0.03,"spell_hit":0.04,"collect":0.02}
static func pitch_for(kind: String,strength: float,serial: int) -> float:
	var spread := float(PITCH_SPREAD.get(kind,0.02))
	var wobble := fposmod(float(serial)*0.618034,1.0)*2.0-1.0
	var weight := 0.0
	if kind in ["land","plate","throw","crate"]:
		weight = -0.06*(clampf(strength,0.0,1.0)-0.5)
	return clampf(1.0+wobble*spread+weight,0.85,1.15)

func _exit_tree() -> void:
	for voice in _voices:
		if is_instance_valid(voice):
			voice.stop()
			voice.stream = null
	_voices.clear()
	_streams.clear()
	_bursts.clear()
