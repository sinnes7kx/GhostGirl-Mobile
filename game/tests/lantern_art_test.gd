extends Node
var failures := 0
func _ready() -> void:
	_run.call_deferred()
func check(ok: bool,label: String) -> void:
	print(("PASS " if ok else "FAIL ")+label)
	if not ok:
		failures += 1
func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
func _run() -> void:
	var room := load("res://rooms/lantern_bride.tscn").instantiate() as Room
	var watch := room.get_node("HiddenWatch")
	watch.save_path = "user://lantern_art_fixture.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(watch.save_path))
	add_child(room)
	await frames(20)
	var art := room.get_node("EnvironmentArt")
	var painting := room.get_node("HallPainting") as TextureRect
	var lantern := room.get_node("Crate") as Crate
	var gate := room.get_node("Gate") as Gate
	check(painting.stretch_mode==TextureRect.STRETCH_KEEP_ASPECT_COVERED and is_equal_approx(painting.size.aspect(),Vector2(painting.texture.get_size()).aspect()),"original painting proportions and aligned floor preserved")
	check(lantern.get_node("PaintedLantern") is Sprite2D and gate.get_node("Bars") is Sprite2D,"native painted puzzle layers exist")
	check(not watch.get_node("PaintedWatch").visible,"secret texture remains hidden before discovery")
	check(is_zero_approx(float(art.get("_energy"))),"shrine begins unlit")
	lantern.global_position = Vector2(910,970)
	PhysicsServer2D.body_set_state(lantern.get_rid(),PhysicsServer2D.BODY_STATE_TRANSFORM,Transform2D(0.0,lantern.global_position))
	await frames(60)
	check(lantern.global_position.distance_to(Vector2(365,598))<10.0 and not lantern._respawning and not gate.is_open,"lost lantern returns home without opening gate")
	lantern.global_position = Vector2(1240,598)
	PhysicsServer2D.body_set_state(lantern.get_rid(),PhysicsServer2D.BODY_STATE_TRANSFORM,Transform2D(0.0,lantern.global_position))
	await frames(90)
	check(gate.is_open and float(art.get("_energy"))>0.95 and room.get_node("Receiver/ShrineHalo").self_modulate.a>0.20,"settled lantern softly lights actual shrine")
	check(not gate.get_node("Bars").visible,"gate texture rises clear of doorway")
	lantern.global_position = Vector2(1090,598)
	PhysicsServer2D.body_set_state(lantern.get_rid(),PhysicsServer2D.BODY_STATE_TRANSFORM,Transform2D(0.0,lantern.global_position))
	await frames(90)
	check(not gate.is_open and float(art.get("_energy"))<0.05 and gate.get_node("Bars").visible,"removing lantern restores darkness and gate")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(watch.save_path))
	print("RESULT %d failures" % failures)
	await preload("res://tests/test_shutdown.gd").finish(self,failures)
