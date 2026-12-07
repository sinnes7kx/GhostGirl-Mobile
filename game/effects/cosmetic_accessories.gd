extends Node2D
## Visual-only accessories using the actual animated sprite transform.
const MAX_TRAIL := 16
const TRAIL_LIFE := 0.9
var head: Texture2D
var companion: Texture2D
var wings: Texture2D
var trail: Texture2D
var head_tint := Color.WHITE
var companion_tint := Color.WHITE
var wings_tint := Color.WHITE
var trail_tint := Color.WHITE
var facing := 1
var _clock := 0.0
var _sprite: AnimatedSprite2D
var _wing_sprite: Sprite2D
var _trail_points: Array[Vector3] = []
var _last_sample := Vector2.ZERO
var _has_sample := false
var _head_id := ""
var preview_motion := false
var _sample_time := 0.0

func bind_sprite(sprite: AnimatedSprite2D) -> void:
	_sprite = sprite
	if _wing_sprite==null:
		_wing_sprite = Sprite2D.new()
		_wing_sprite.name = "WingsBehindBody"
		_wing_sprite.z_index = -1
		_wing_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		add_child(_wing_sprite)

func set_look(head_instance: Dictionary, companion_instance: Dictionary, wing_instance: Dictionary = {}, trail_instance: Dictionary = {}) -> void:
	_head_id = str(head_instance.get("id",""))
	head = Cosmetics.look_texture(_head_id) if not head_instance.is_empty() else null
	companion = Cosmetics.look_texture(str(companion_instance.get("id",""))) if not companion_instance.is_empty() else null
	wings = Cosmetics.look_texture(str(wing_instance.get("id",""))) if not wing_instance.is_empty() else null
	trail = Cosmetics.look_texture(str(trail_instance.get("id",""))) if not trail_instance.is_empty() else null
	head_tint = Cosmetics.look_tint(head_instance)
	companion_tint = Cosmetics.look_tint(companion_instance)
	wings_tint = Cosmetics.look_tint(wing_instance)
	trail_tint = Cosmetics.look_tint(trail_instance)
	_trail_points.clear()
	_has_sample = false
	if _wing_sprite!=null:
		_wing_sprite.texture = wings
		_wing_sprite.visible = wings!=null
	set_process(head!=null or companion!=null or wings!=null or trail!=null)
	queue_redraw()

func _frame_point(uv: Vector2, fallback: Vector2) -> Vector2:
	if not is_instance_valid(_sprite) or _sprite.sprite_frames==null:
		return fallback
	var texture := _sprite.sprite_frames.get_frame_texture(_sprite.animation,_sprite.frame)
	if texture==null:
		return fallback
	var local := (uv-Vector2(0.5,0.5))*texture.get_size()+_sprite.offset
	if _sprite.flip_h:
		local.x = -local.x
	return to_local(_sprite.to_global(local))

func _body_scale() -> float:
	if not is_instance_valid(_sprite) or _sprite.sprite_frames==null:
		return 1.0
	var texture := _sprite.sprite_frames.get_frame_texture(_sprite.animation,_sprite.frame)
	if texture==null:
		return 1.0
	return clampf(texture.get_height()*_sprite.global_transform.y.length()/maxf(global_transform.y.length(),0.001)/108.6,0.45,3.0)

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_clock += minf(delta,0.1)
	var alpha := _sprite.modulate.a if is_instance_valid(_sprite) else 1.0
	self_modulate.a = alpha
	if _wing_sprite!=null and wings!=null:
		var factor := _body_scale()
		_wing_sprite.position = _frame_point(Vector2(0.5,0.47),Vector2(0,-55))
		_wing_sprite.rotation = _sprite.rotation*0.75 if is_instance_valid(_sprite) else 0.0
		_wing_sprite.scale = Vector2((86.0+4.0*sin(_clock*4.0))*factor/wings.get_width(),76.0*factor/wings.get_height())
		_wing_sprite.modulate = Color(wings_tint,0.86*alpha)
	if trail!=null:
		_update_trail(delta,alpha)
	queue_redraw()

func _update_trail(delta: float, alpha: float) -> void:
	for i in range(_trail_points.size()-1,-1,-1):
		_trail_points[i].z += delta
		if _trail_points[i].z>=TRAIL_LIFE:
			_trail_points.remove_at(i)
	_sample_time += delta
	var at := to_global(_frame_point(Vector2(0.5,0.88),Vector2(0,-6)))
	if preview_motion:
		at = to_global(Vector2(25.0*sin(_clock*2.7),-4.0))
	if not _has_sample or alpha<0.7 or at.distance_to(_last_sample)>180.0:
		_trail_points.clear()
		_last_sample = at
		_has_sample = true
		return
	if _sample_time>=0.055 and at.distance_to(_last_sample)>=7.0:
		_sample_time = 0.0
		_trail_points.append(Vector3(at.x,at.y,0.0))
		_last_sample = at
		if _trail_points.size()>MAX_TRAIL:
			_trail_points.pop_front()

func _draw() -> void:
	var factor := _body_scale()
	if trail!=null:
		for i in _trail_points.size():
			var point := _trail_points[i]
			var life := clampf(1.0-point.z/TRAIL_LIFE,0.0,1.0)
			var at := to_local(Vector2(point.x,point.y))+Vector2(sin(float(i)*2.1)*7.0,-point.z*12.0)
			var extent := Vector2.ONE*(9.0+life*7.0)*factor
			draw_set_transform(at,point.z*2.1+float(i))
			draw_texture_rect(trail,Rect2(-extent*0.5,extent),false,Color(trail_tint,life*0.72))
		draw_set_transform(Vector2.ZERO)
	if head!=null:
		var uv := Vector2(0.5,0.17)
		if is_instance_valid(_sprite) and String(_sprite.animation).begins_with("hook_swing"):
			uv.y = 0.29
		var at := _frame_point(uv,Vector2(0,-96))
		var extent := Vector2.ONE*38.0*factor
		if _head_id.begins_with("halo_"):
			at.y -= 9.0*factor
		draw_texture_rect(head,Rect2(at-extent*0.5,extent),false,head_tint)
	if companion!=null:
		var at := _frame_point(Vector2(0.5,0.47),Vector2(0,-62))+Vector2(-float(facing)*45.0,-8.0+sin(_clock*2.0)*5.0)*factor
		var extent := Vector2.ONE*26.0*factor
		draw_texture_rect(companion,Rect2(at-extent*0.5,extent),false,companion_tint)
