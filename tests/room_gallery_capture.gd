extends Node
## Developer tool (not a test): renders every campaign room plus the hub to PNGs
## for visual review. Run windowed:
##   godot --path . res://tests/room_gallery_capture.tscn -- --out=<dir> [--rooms=a,b]
const ROOMS := ["weighed_door", "lantern_bride", "checkerboard_sacristy", "second_hand", "moon_lock", "long_chain", "falling_weight", "wandering_anchor", "hall_of_reflections", "moonwoven_passage", "borrowed_light", "ancient_reliquary", "seamstress"]

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	var out := ProjectSettings.globalize_path("user://room_gallery")
	var only: Array = []
	var look_at := {}
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out = arg.substr(6)
		elif arg.begins_with("--rooms="):
			only = arg.substr(8).split(",")
		elif arg.begins_with("--look="):
			var parts := arg.substr(7).split(":")
			if parts.size()==3:
				look_at[parts[0]] = Vector2(float(parts[1]),float(parts[2]))
	DirAccess.make_dir_recursive_absolute(out)
	for room_id: String in ROOMS:
		if not only.is_empty() and not only.has(room_id):
			continue
		var room := (load("res://rooms/"+room_id+".tscn") as PackedScene).instantiate()
		add_child(room)
		if look_at.has(room_id):
			var pl := room.get_node_or_null("Player") as Node2D
			if pl!=null:
				pl.global_position = look_at[room_id]
		for i in 90:
			await get_tree().physics_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out.path_join(room_id+".png"))
		print("captured ", room_id)
		room.queue_free()
		await get_tree().process_frame
	get_tree().quit()
