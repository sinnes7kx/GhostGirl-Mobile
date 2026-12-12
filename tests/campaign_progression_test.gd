extends Node
var failures := 0
func _ready() -> void:
	_run.call_deferred()
func check(ok: bool,label: String) -> void:
	print(("PASS " if ok else "FAIL ")+label)
	if not ok:
		failures += 1
func _run() -> void:
	var path := "user://campaign_progression_fixture.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var records := StopwatchRecords.new(path)
	check(StopwatchRecords.ROOMS.size()==StopwatchRecords.NAMES.size() and StopwatchRecords.ROOMS.size()==StopwatchRecords.TARGETS.size(),"aligned registry and medal targets")
	for i in StopwatchRecords.ROOMS.size():
		var id: String = StopwatchRecords.ROOMS[i]
		var scene := StopwatchRecords.scene_path(id)
		check(records.resume_scene()==scene,"resume first uncleared "+id)
		var packed := load(scene) as PackedScene
		check(packed!=null,"scene exists "+id)
		if packed==null:
			continue
		var room := packed.instantiate() as Room
		add_child(room)
		await get_tree().process_frame
		var hud = room.get_node("HUD")
		var expected := StopwatchRecords.scene_path(StopwatchRecords.ROOMS[i+1]) if i+1<StopwatchRecords.ROOMS.size() else "res://ui/main_menu.tscn"
		check(hud.completion_destination()==expected,"completion links "+id)
		check(not room.has_method("daily_result"),"ordinary campaign completion "+id)
		room.queue_free()
		await get_tree().process_frame
		records.record_clear(id,25000,false)
		records = StopwatchRecords.new(path)
		check(records.entry(id).clears==1 and records.entry(id).best==25000,"clear persists "+id)
	check(records.resume_scene()==StopwatchRecords.scene_path(StopwatchRecords.ROOMS[0]),"all cleared can replay from start")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("RESULT %d failures" % failures)
	await preload("res://tests/test_shutdown.gd").finish(self,failures)
