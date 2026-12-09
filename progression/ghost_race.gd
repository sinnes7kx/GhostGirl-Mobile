extends Node2D
## Sprite-only opponent: no bodies, areas, puzzle groups or input simulation.
var room_id := ""
var ticks := 0
var samples: Array = []
var opponent: Dictionary = {}
var _source: AnimatedSprite2D
var _ghost: Sprite2D
var _index := 0
var _done := false

func configure(player: Player, room: String, tape: Dictionary = {}) -> void:
	room_id = room
	_source = player.get_node("Visuals/AnimatedSprite2D") as AnimatedSprite2D
	opponent = GhostTape.validate(tape)
	if opponent.get("room","")!=room_id:
		opponent = {}
	if not opponent.is_empty():
		_ghost = Sprite2D.new()
		_ghost.name = "Echo"
		_ghost.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		_ghost.z_index = 1
		add_child(_ghost)
		_show_tick(0.0)

func _physics_process(_delta: float) -> void:
	if _done or not is_instance_valid(_source) or get_tree().paused or Controls.scene_veil.active:
		return
	if ticks==0:
		_capture(0)
	ticks += 1
	if ticks<=GhostTape.MAX_TICKS and ticks%GhostTape.STEP==0:
		_capture(ticks)
	if is_instance_valid(_ghost):
		_show_tick(float(ticks))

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
	if not atlas.has_animation(anim) or int(a[4])>=atlas.get_frame_count(anim):
		_ghost.hide()
		return
	_ghost.texture = atlas.get_frame_texture(anim,int(a[4]))
	var start := Vector2(float(a[1]),float(a[2]))
	var end := Vector2(float(b[1]),float(b[2]))
	# Avoid streaking across the screen when a recorded death teleports.
	_ghost.global_position = start.lerp(end,t) if start.distance_to(end)<180.0 else start
	_ghost.rotation = lerp_angle(float(a[5]),float(b[5]),t)
	_ghost.flip_h = bool(a[6])
	_ghost.offset = Vector2(float(a[7]),float(a[8]))
	_ghost.scale = Vector2(float(a[9]),float(a[10]))
	_ghost.modulate = Color(0.50,0.82,1.0,0.48*float(a[11]))
	_ghost.show()

func finish(directory: String = GhostTape.DIRECTORY) -> int:
	if _done:
		return GhostTape.milliseconds(ticks)
	_done = true
	if ticks>0 and ticks<=GhostTape.MAX_TICKS and not samples.is_empty():
		_capture(ticks)
		GhostTape.save_best({"version":GhostTape.VERSION,"room":room_id,"ticks":ticks,"samples":samples},directory)
	return GhostTape.milliseconds(ticks)
