extends RefCounted
## Deterministic gameplay fixtures run with --fixed-fps, much faster than the
## real-time audio mixer. Stop voices while they are still attached, destroy the
## fixture's scene nodes, and let the mixer retire stopped playback references.
## This does not disable playback, change assertions, or ignore engine errors.
static func finish(fixture: Node, result: int) -> void:
	var tree := fixture.get_tree()
	for node in fixture.find_children("*", "AudioStreamPlayer2D", true, false):
		var voice := node as AudioStreamPlayer2D
		voice.stop()
	for child in fixture.get_children():
		child.queue_free()
	await tree.process_frame
	# Pump several frames as well as wall-clock time; a sleep alone does not
	# allow AudioServer's main-thread cleanup to run.
	for i in 30:
		OS.delay_msec(10)
		await tree.process_frame
	tree.quit(result)
