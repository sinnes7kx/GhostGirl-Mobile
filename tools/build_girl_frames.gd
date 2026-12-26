extends SceneTree
## Rebuilds player/ghost_girl_frames.tres after new sheets were packed:
## godot --headless --path . -s res://tools/build_girl_frames.gd
func _initialize() -> void:
	var frames: SpriteFrames = preload("res://player/animation_atlases.gd").build()
	var path := "res://player/ghost_girl_frames.tres"
	frames.take_over_path(path)
	print("saved ", frames.get_animation_names().size(), " animations: ", error_string(ResourceSaver.save(frames, path)))
	quit()
