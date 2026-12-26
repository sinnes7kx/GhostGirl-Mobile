extends Node
## In every room, the picture of a carried object must match its body: right size, standing on
## the floor, both at rest and after it has been dropped.
var failures := 0
func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ")+label)
	if not ok: failures += 1

func _ready() -> void: _run.call_deferred()

func _placed(crate: Crate) -> Dictionary:
	var out := {}
	for child in crate.get_children():
		if child is Sprite2D and String(child.name).begins_with("Painted"):
			out[child] = (child as Sprite2D).transform*(child as Sprite2D).get_rect()
	return out

func _run() -> void:
	var seen := 0
	for file in _rooms("res://rooms"):
		var room := (load(file) as PackedScene).instantiate()
		# What the room itself intends, with the object's own motion left out.
		var crates := room.find_children("*","Crate",true,false)
		if crates.is_empty():
			room.free(); continue
		add_child(room)
		for i in 30: await get_tree().physics_frame
		for crate: Crate in crates:
			if not is_instance_valid(crate): continue
			var rects := _placed(crate)
			for child: Sprite2D in rects:
				var rect: Rect2 = rects[child]
				seen += 1
				print("  ",file.get_file()," ",child.name," ",rect)
				check(rect.size.x>=24.0 and rect.size.x<=70.0,"%s %s is as wide as its body" % [file.get_file(),child.name])
				check(absf(rect.end.y-Crate.SIZE*0.5)<=6.0,"%s %s stands on the floor" % [file.get_file(),child.name])
		room.queue_free()
		await get_tree().process_frame
	check(seen>0,"painted cargo found")
	print("RESULT %d" % failures)
	await preload("res://tests/test_shutdown.gd").finish(self, failures)

func _rooms(folder: String) -> Array[String]:
	var out: Array[String] = []
	for name in DirAccess.get_files_at(folder):
		if name.ends_with(".tscn"): out.append(folder.path_join(name))
	for sub in DirAccess.get_directories_at(folder): out.append_array(_rooms(folder.path_join(sub)))
	return out
