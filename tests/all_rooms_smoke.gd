extends Node
## Run against the actual project and autoloads, not stub services.
const ROOMS := ["weighed_door", "lantern_bride", "checkerboard_sacristy",
	"second_hand", "moon_lock", "long_chain", "falling_weight", "wandering_anchor", "hall_of_reflections", "moonwoven_passage", "borrowed_light", "ancient_reliquary"]
const ATLASES := ["idle", "nails", "walk", "air", "fall", "calm", "swing", "hook", "aerial", "magic", "throw", "carry"]
var failures := 0
const FIT := preload("res://effects/backdrop_fit.gd")

func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	for extent in [Vector2(1280,720),Vector2(2560,1080),Vector2(720,1280),Vector2(1024,768)]:
		var fitted := FIT.contained_rect(extent,Vector2(1536,1024))
		check(Rect2(Vector2.ZERO,extent).grow(0.01).encloses(fitted) and is_equal_approx(fitted.size.aspect(),1.5),"uniform backdrop fit "+str(extent))
	for atlas in ATLASES:
		for layer in ["body", "dress", "hair"]:
			var texture := load("res://art/player/girl/%s_%s.png" % [atlas, layer]) as Texture2D
			check(texture != null and texture.get_size() == Vector2(1600, 2048), "sprite sheet %s %s" % [atlas, layer])
	for i in ROOMS.size():
		var name_of_room: String = ROOMS[i]
		var packed := load("res://rooms/" + name_of_room + ".tscn") as PackedScene
		check(packed != null, "load " + name_of_room)
		if packed == null:
			continue
		var room := packed.instantiate()
		add_child(room)
		for frame in 20:
			await get_tree().physics_frame
		var player := room.get_node_or_null("Player") as Player
		var atmosphere := room.get_node_or_null("Atmosphere") as CanvasLayer
		var hud := room.get_node_or_null("HUD") as CanvasLayer
		check(player != null and player.is_on_floor(), name_of_room + " player starts grounded")
		var painting := room.get_node_or_null("HallPainting") as TextureRect
		if painting != null:
			var camera_rect: Rect2i = room.camera_bounds if room.camera_bounds.has_area() else room.bounds
			check(Rect2(camera_rect).encloses(painting.get_rect()),name_of_room + " camera bounds include full aligned painting")
		if room is KitChamber:
			var garden := room.get_node_or_null("Backdrop") as Node2D
			check(garden != null and garden.z_index < 0 and garden.get_child_count() > 5 and hud != null, name_of_room + " living backdrop behind the room")
		else:
			check(atmosphere != null and hud != null and atmosphere.layer < hud.layer, name_of_room + " atmosphere below HUD")
		if atmosphere!=null:
			check(is_instance_valid(atmosphere._ambient) and not atmosphere._ambient._samples.is_empty() and atmosphere._ambient._samples.size()<=180,name_of_room+" bounded themed ambient effect")
		for child in room.get_children():
			if child is TextureRect and String(child.name).ends_with("Painting"):
				check(child.texture_filter==CanvasItem.TEXTURE_FILTER_LINEAR and child.stretch_mode in [TextureRect.STRETCH_KEEP_ASPECT_CENTERED,TextureRect.STRETCH_KEEP_ASPECT_COVERED],name_of_room+" painting never stretched")
				var edge := child.get_node_or_null("PaintingEdgeFill") as ColorRect
				check(edge!=null and edge.mouse_filter==Control.MOUSE_FILTER_IGNORE,name_of_room+" aspect-safe edge treatment")
		if hud != null and i + 1 < ROOMS.size():
			check(hud.get("next_room") == "res://rooms/" + ROOMS[i + 1] + ".tscn", name_of_room + " next room exists")
		room.queue_free()
		await get_tree().process_frame
		await get_tree().process_frame
	var parlour := load("res://rooms/seamstress.tscn") as PackedScene
	check(parlour != null, "load Seamstress Parlour")
	if parlour != null:
		var instance := parlour.instantiate()
		add_child(instance)
		for frame in 5:
			await get_tree().process_frame
		instance.queue_free()
		await get_tree().process_frame
	print("RESULT %d failures" % failures)
	await preload("res://tests/test_shutdown.gd").finish(self, 1 if failures > 0 else 0)
