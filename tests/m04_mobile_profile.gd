extends Node
## Opt-in developer scene. Run without --fixed-fps; normal game never loads it.
@export_file("*.tscn") var room_path := "res://rooms/weighed_door.tscn"
@export_range(0.5,120.0,0.5) var sample_seconds := 20.0
@export_range(0.0,20.0,0.5) var warmup_seconds := 3.0
var _room: Node
var _samples: Array[float] = []
var _last_us := 0
var _started_us := 0
var _load_ms := 0.0
var _peak_memory := 0.0
var _peak_draw_calls := 0.0
var _peak_nodes := 0.0
var _peak_process_ms := 0.0
var _peak_physics_ms := 0.0
func _ready() -> void:
	_run.call_deferred()
func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--profile-seconds="):
			sample_seconds = clampf(arg.get_slice("=",1).to_float(),0.5,120.0)
		elif arg.begins_with("--profile-room="):
			room_path = arg.get_slice("=",1)
	if not ResourceLoader.exists(room_path,"PackedScene"):
		push_error("Profile room not found: "+room_path)
		get_tree().quit(1)
		return
	var start := Time.get_ticks_usec()
	_room = load(room_path).instantiate()
	add_child(_room)
	_load_ms = float(Time.get_ticks_usec()-start)/1000.0
	await get_tree().create_timer(warmup_seconds,true,false,true).timeout
	_started_us = Time.get_ticks_usec()
	_last_us = _started_us
	while Time.get_ticks_usec()-_started_us < sample_seconds*1000000.0:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		_samples.append(float(now-_last_us)/1000.0)
		_last_us = now
		_peak_memory = maxf(_peak_memory,Performance.get_monitor(Performance.MEMORY_STATIC))
		_peak_draw_calls = maxf(_peak_draw_calls,Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		_peak_nodes = maxf(_peak_nodes,Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
		_peak_process_ms = maxf(_peak_process_ms,Performance.get_monitor(Performance.TIME_PROCESS)*1000.0)
		_peak_physics_ms = maxf(_peak_physics_ms,Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)*1000.0)
	_report()
	await preload("res://tests/test_shutdown.gd").finish(self,0)
func percentile(sorted: Array[float], fraction: float) -> float:
	return sorted[clampi(ceili(sorted.size()*fraction)-1,0,sorted.size()-1)] if not sorted.is_empty() else 0.0
func _report() -> void:
	_samples.sort()
	var sum_ms := 0.0
	var over_60 := 0
	var over_30 := 0
	for ms in _samples:
		sum_ms += ms
		over_60 += int(ms>1000.0/60.0)
		over_30 += int(ms>1000.0/30.0)
	var report := {
		"room":room_path, "engine":Engine.get_version_info().get("string","unknown"),
		"os":OS.get_name(), "model":OS.get_model_name(), "mobile":OS.has_feature("mobile"),
		"display_backend":DisplayServer.get_name(), "viewport":str(get_viewport().get_visible_rect().size),
		"display_safe_area":str(DisplayServer.get_display_safe_area()),
		"load_and_ready_ms":_load_ms, "sample_count":_samples.size(), "elapsed_ms":sum_ms,
		"average_fps":1000.0*_samples.size()/maxf(sum_ms,0.001),
		"frame_p50_ms":percentile(_samples,0.5), "frame_p95_ms":percentile(_samples,0.95),
		"frame_p99_ms":percentile(_samples,0.99), "frame_max_ms":percentile(_samples,1.0),
		"frames_over_60fps_budget":over_60, "frames_over_30fps_budget":over_30,
		"peak_static_memory_bytes":_peak_memory, "peak_draw_calls":_peak_draw_calls,
		"peak_nodes":_peak_nodes, "peak_process_ms":_peak_process_ms, "peak_physics_ms":_peak_physics_ms,
		"note":"Frame intervals are wall-clock, not GPU timings. Static memory is Godot's monitor, not process RSS."
	}
	var json := JSON.stringify(report,"\t")
	print("M04_PROFILE "+json)
	var file := FileAccess.open("user://m04_mobile_profile.json",FileAccess.WRITE)
	if file!=null:
		file.store_string(json)
