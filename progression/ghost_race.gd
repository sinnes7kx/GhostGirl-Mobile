extends Node2D
## Sprite-only opponent: no bodies, areas, puzzle groups or input simulation.
## The echo keeps a glowing aura and a short trail (drawn here, not as nodes,
## so it stays a single-child race) and reports lead changes for live feedback.
signal lead_changed(player_ahead: bool)
var room_id := ""
var ticks := 0
var samples: Array = []
var opponent: Dictionary = {}
var _source: AnimatedSprite2D
var _ghost: Sprite2D
var _index := 0
var _done := false
var _trail: PackedVector2Array = PackedVector2Array()
var _exit_point := Vector2.INF
var _player_ahead := true
var _lead_known := false
var _clock := 0.0
const ATLASES := preload("res://player/animation_atlases.gd")
const ECHO_TINT := Color(0.50, 0.82, 1.0)

func configure(player: Player, room: String, tape: Dictionary = {}) -> void:
	room_id = room
	_source = player.get_node("Visuals/AnimatedSprite2D") as AnimatedSprite2D
	opponent = GhostTape.validate(tape)
	if opponent.get("room","")!=room_id:
		opponent = {}
	var room_node := player.get_parent()
	if room_node != null:
		var exit := room_node.get_node_or_null("Exit") as Node2D
		if exit != null:
			_exit_point = exit.global_position
	if not opponent.is_empty():
		_ghost = Sprite2D.new()
		_ghost.name = "Echo"
		_ghost.z_index = 1
		add_child(_ghost)
		_show_tick(0.0)

func _physics_process(_delta: float) -> void:
	if _done or not is_instance_valid(_source) or get_tree().paused or Controls.scene_veil.active:
		return
	if ticks==0:
		_capture(0)
	ticks += 1
	_clock += get_physics_process_delta_time()
	if ticks<=GhostTape.MAX_TICKS and ticks%GhostTape.STEP==0:
		_capture(ticks)
	if is_instance_valid(_ghost):
		_show_tick(float(ticks))
		_update_lead()
		queue_redraw()


## Whoever is closer to the room exit is leading. On a lead change, flash a
## sparkle and a soft whoosh at the player so an overtake is felt, not just seen.
func _update_lead() -> void:
	if not _ghost.visible or _exit_point == Vector2.INF:
		return
	var player := _source.get_parent().get_parent() as Node2D
	if player == null:
		return
	var ahead := player.global_position.distance_to(_exit_point) <= _ghost.global_position.distance_to(_exit_point)
	if not _lead_known:
		_lead_known = true
		_player_ahead = ahead
		return
	if ahead != _player_ahead:
		_player_ahead = ahead
		lead_changed.emit(ahead)
		GameplayFeedback.play_at(player, "collect" if ahead else "spell_miss", player.global_position + Vector2(0, -45), 0.7)

func _capture(tick: int) -> void:
	if not samples.is_empty() and int(samples[-1][0])==tick:
		return
	var p := _source.global_position
	var sc := _source.global_scale.abs()
	samples.append([tick,p.x,p.y,str(_source.animation),_source.frame,_source.global_rotation,_source.flip_h,_source.offset.x,_source.offset.y,sc.x,sc.y,_source.modulate.a])

func _show_tick(tick: float) -> void:
	var frames: Array = opponent.samples
	if tick>float(opponent.ticks):
		_ghost.hide()
		return
	while _index+1<frames.size() and float(frames[_index+1][0])<=tick:
		_index+=1
	var a: Array = frames[_index]
	var b: Array = frames[mini(_index+1,frames.size()-1)]
	var t := clampf((tick-float(a[0]))/maxf(1.0,float(b[0])-float(a[0])),0.0,1.0)
	var atlas := _source.sprite_frames
	var anim := StringName(str(a[3]))
	if not ATLASES.show_cell(_ghost,atlas,anim,int(a[4])):
		_ghost.hide()
		return
	var start := Vector2(float(a[1]),float(a[2]))
	var end := Vector2(float(b[1]),float(b[2]))
	# Avoid streaking across the screen when a recorded death teleports.
	var here := start.lerp(end,t) if start.distance_to(end)<180.0 else start
	var jumped := _ghost.global_position.distance_to(here)>90.0
	_ghost.global_position = here
	if jumped:
		_ghost.reset_physics_interpolation()
	_ghost.rotation = lerp_angle(float(a[5]),float(b[5]),t)
	_ghost.flip_h = bool(a[6])
	_ghost.offset = Vector2(float(a[7]),float(a[8]))
	_ghost.scale = Vector2(float(a[9]),float(a[10]))
	_ghost.modulate = Color(ECHO_TINT, 0.48*float(a[11]))
	_ghost.show()
	# Short world-space trail behind the echo.
	if _trail.is_empty() or _trail[_trail.size()-1].distance_to(_ghost.position) >= 9.0:
		_trail.append(_ghost.position)
		if _trail.size() > 10:
			_trail.remove_at(0)


func _draw() -> void:
	if not is_instance_valid(_ghost) or not _ghost.visible:
		return
	# Comet trail.
	for i in range(1, _trail.size()):
		var strength := float(i) / float(_trail.size())
		draw_line(_trail[i-1], _trail[i], Color(ECHO_TINT, 0.16 * strength), 2.0 + 5.0 * strength, true)
	# Soft breathing aura around the echo.
	var pulse := 0.5 + 0.5 * sin(_clock * 4.0)
	var c := _ghost.position + Vector2(0, -46)
	draw_circle(c, 30.0 + 6.0 * pulse, Color(ECHO_TINT, 0.10))
	draw_circle(c, 18.0 + 4.0 * pulse, Color(ECHO_TINT.lerp(Color.WHITE, 0.4), 0.10))

func finish(directory: String = GhostTape.DIRECTORY) -> int:
	if _done:
		return GhostTape.milliseconds(ticks)
	_done = true
	if ticks>0 and ticks<=GhostTape.MAX_TICKS and not samples.is_empty():
		_capture(ticks)
		GhostTape.save_best({"version":GhostTape.VERSION,"room":room_id,"ticks":ticks,"samples":samples},directory)
	return GhostTape.milliseconds(ticks)
