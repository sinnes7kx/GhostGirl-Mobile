extends RefCounted
## The Memory Chest's own sounds, made by tools/audio/make_chest.py. They are heard close by wherever
## the chest stands and ring on over the card with the find. One sound in five sizes, not five sounds.
const LEVELS := {"latch": -15.0, "hinge": -20.0, "gather": -17.0, "open": -11.0, "reveal": -13.0}

static func play(tree: SceneTree, kind: String, tier: int = -1) -> AudioStreamPlayer:
	if tree == null:
		return null
	var voice := AudioStreamPlayer.new()
	voice.bus = &"SFX"
	voice.process_mode = Node.PROCESS_MODE_ALWAYS
	voice.stream = load("res://audio/chest_%s%s.wav" % [kind, "" if tier < 0 else "_%d" % tier]) as AudioStream
	voice.volume_db = float(LEVELS[kind]) + 0.6 * maxi(tier, 0)
	voice.finished.connect(voice.queue_free)
	tree.root.add_child(voice)
	voice.play()
	return voice
