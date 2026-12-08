extends RefCounted
## Deterministic fixtures advance simulation faster than the real audio mixer.
## Shut down the whole tree's audio, including persistent autoload menu players,
## before freeing nodes. Never disable sound or suppress engine diagnostics.
const FEEDBACK := preload("res://ui/menu_feedback.gd")

static func _stop_voices(root: Node) -> void:
	for type: String in ["AudioStreamPlayer","AudioStreamPlayer2D","AudioStreamPlayer3D"]:
		for node in root.find_children("*",type,true,false):
			node.stop()
			node.stream = null

static func finish(fixture: Node, result: int) -> void:
	var tree := fixture.get_tree()
	# Menu feedback lives under Controls, outside the fixture subtree.
	# Prevent focus/visibility callbacks during teardown from starting new notes.
	FEEDBACK.begin_shutdown()
	_stop_voices(tree.root)
	for child in fixture.get_children():
		child.queue_free()
	await tree.process_frame
	# Pump wall time and process frames so AudioServer retires stopped voices.
	for i in 30:
		OS.delay_msec(10)
		await tree.process_frame
	_stop_voices(tree.root)
	FEEDBACK.release_cached_sounds()
	for i in 10:
		OS.delay_msec(10)
		await tree.process_frame
	tree.quit(result)
