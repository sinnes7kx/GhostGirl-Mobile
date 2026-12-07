extends Node2D
## Visual-only accessories using the actual animated sprite transform.
const MOTION := preload("res://effects/cosmetic_motion.gd")
const MAX_TRAIL := 24
const TRAIL_LIFE := 1.15

class Mote:
	var at := Vector2.ZERO
	var speed := Vector2.ZERO
	var age := 0.0
	var duration := 1.0
	var angle := 0.0
	var spin := 0.0
	var extent := 12.0
	var phase := 0.0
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
var _wing_right: Sprite2D
var _wing_id := ""
var _trail_id := ""
var _flap := Vector2(0.86,0.0)
var _lean := Vector2.ZERO
var _wing_size := Vector2.ZERO
var _motion_velocity := Vector2.ZERO
var _grounded := true
var _trail_points: Array[Mote] = []
var _serial := 0
var _particle_tex: Texture2D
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
		_wing_right = Sprite2D.new()
		_wing_right.name = "RightWingBehindBody"
		_wing_right.z_index = -1
		_wing_right.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		add_child(_wing_right)

func set_motion(speed: Vector2, grounded: bool) -> void:
	_motion_velocity = speed
	_grounded = grounded

func set_look(head_instance: Dictionary, companion_instance: Dictionary, wing_instance: Dictionary = {}, trail_instance: Dictionary = {}) -> void:
	_head_id = str(head_instance.get("id",""))
	_wing_id = str(wing_instance.get("id",""))
	_trail_id = str(trail_instance.get("id",""))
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
	_sample_time = 0.0
	_flap = Vector2(0.86,0.0)
	_lean = Vector2.ZERO
	_particle_tex = trail
	# The installed 256px Moon Dust painting has distinct bright star regions.
	# Sample an actual painted star rather than repeating the entire trail card.
	if _trail_id=="trail_moon_dust" and trail!=null and Cosmetics.PAINTED.world(_trail_id)==trail and trail.get_size()==Vector2(256,256):
		var crop := AtlasTexture.new()
		crop.atlas = trail
		crop.region = Rect2(147,114,64,64)
		crop.filter_clip = true
		_particle_tex = crop
	_configure_wings()
	set_process(head!=null or companion!=null or wings!=null or trail!=null)
	queue_redraw()

func _configure_wings() -> void:
	if _wing_sprite==null or _wing_right==null:
		return
	_wing_sprite.visible = wings!=null
	_wing_right.visible = wings!=null
	if wings==null:
		_wing_sprite.texture = null
		_wing_right.texture = null
		return
	_wing_size = wings.get_size()
	var mid := floorf(_wing_size.x*0.5)
	for side in 2:
		var region := AtlasTexture.new()
		region.atlas = wings
		region.region = Rect2(0,0,mid,_wing_size.y) if side==0 else Rect2(mid,0,_wing_size.x-mid,_wing_size.y)
		region.filter_clip = true
		var layer: Sprite2D = _wing_sprite if side==0 else _wing_right
		layer.texture = region
		layer.centered = false
		# The painted moth clasp is near 45% height; the feathered clasp
		# sits higher at 35%. Pivot at the actual center ornament.
		var pivot_y := 0.35 if _wing_id=="wings_nocturne" else 0.45
		layer.offset = Vector2(-mid if side==0 else 0.0,-_wing_size.y*pivot_y)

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
		_update_wings(delta,alpha)
	if trail!=null:
		_update_trail(delta,alpha)
	queue_redraw()

func _update_wings(delta: float, alpha: float) -> void:
	var factor := _body_scale()
	var pale := _wing_id=="wings_pale_moth"
	var speed := _motion_velocity
	var grounded := _grounded
	if preview_motion:
		speed = Vector2(sin(_clock*1.5)*100.0,cos(_clock*1.5)*70.0)
		grounded = false
	var target := MOTION.wing_target(speed,grounded,pale,_clock)
	_flap = MOTION.spring(_flap,target,delta,92.0 if pale else 47.0,14.0 if pale else 11.0)
	var drag := clampf(-speed.x/850.0,-0.27,0.27)
	_lean = MOTION.spring(_lean,drag,delta,68.0 if pale else 42.0,13.0)
	var anchor := _frame_point(Vector2(0.5,0.45),Vector2(0,-57))
	var body_angle := _sprite.rotation if is_instance_valid(_sprite) else 0.0
	var extent := 95.0 if pale else 88.0
	var base := extent*factor/maxf(_wing_size.x,1.0)
	# Split original painting at the central clasp. Each wing pivots there,
	# with damped drag, independent flex and a subtle asymmetric flutter.
	for side in 2:
		var layer: Sprite2D = _wing_sprite if side==0 else _wing_right
		var sign_side := -1.0 if side==0 else 1.0
		layer.position = anchor
		layer.rotation = body_angle+_lean.x+sign_side*(1.0-_flap.x)*0.32
		layer.scale = Vector2(base*clampf(_flap.x+sign_side*sin(_clock*3.1)*0.025,0.50,1.15),base)
		layer.modulate = Color(Color.WHITE.lerp(wings_tint,0.42),0.90*alpha)

func _update_trail(delta: float, alpha: float) -> void:
	var dt := minf(delta,0.10)
	var rose := _trail_id=="trail_rose_petals"
	for i in range(_trail_points.size()-1,-1,-1):
		var mote := _trail_points[i]
		mote.age += dt
		if mote.age>=mote.duration:
			_trail_points.remove_at(i)
			continue
		mote.speed.x += sin(mote.age*4.0+mote.phase)*(15.0 if rose else 8.0)*dt
		mote.speed.y += (26.0 if rose else -10.0)*dt
		mote.speed *= exp(-dt*(0.6 if rose else 0.85))
		mote.at += mote.speed*dt
		mote.angle += mote.spin*dt
	_sample_time += dt
	# Sample the stable body origin, not individual foot animation bob.
	var at := to_global(Vector2(0,-12))
	var movement := _motion_velocity
	if preview_motion:
		at = to_global(Vector2(27.0*sin(_clock*2.7),-12.0))
		movement = Vector2(cos(_clock*2.7)*72.0,0)
	if not _has_sample or alpha<0.7 or at.distance_to(_last_sample)>180.0:
		_trail_points.clear()
		_last_sample = at
		_has_sample = true
		_sample_time = 0.0
		return
	if _sample_time>=0.045 and at.distance_to(_last_sample)>=7.0 and movement.length()>12.0:
		_sample_time = 0.0
		_serial = (_serial+1)%10000
		var mote := Mote.new()
		var phase := float(_serial)*2.399963
		mote.phase = phase
		mote.at = at+Vector2(sin(phase)*5.0,cos(phase)*5.0)
		mote.speed = -movement*0.09+Vector2(sin(phase)*15.0,(-12.0 if rose else -24.0)+cos(phase)*9.0)
		mote.duration = TRAIL_LIFE+(0.20 if not rose else 0.0)+sin(phase)*0.15
		mote.angle = phase
		mote.spin = (1.7 if rose else 0.55)*cos(phase)
		mote.extent = (13.0 if rose else 10.0)+sin(phase)*3.0
		_trail_points.append(mote)
		_last_sample = at
		if _trail_points.size()>MAX_TRAIL:
			_trail_points.pop_front()

func _draw() -> void:
	var factor := _body_scale()
	if _particle_tex!=null:
		for mote: Mote in _trail_points:
			var progress := clampf(mote.age/mote.duration,0.0,1.0)
			var life := smoothstep(0.0,0.10,progress)*(1.0-smoothstep(0.35,1.0,progress))
			var shimmer := 1.0 if _trail_id=="trail_rose_petals" else 0.68+0.32*sin(mote.age*9.0+mote.phase)
			var extent := Vector2.ONE*mote.extent*factor*(0.78+0.30*sin(progress*PI))
			draw_set_transform(to_local(mote.at),mote.angle)
			draw_texture_rect(_particle_tex,Rect2(-extent*0.5,extent),false,Color(Color.WHITE.lerp(trail_tint,0.44),life*shimmer*0.78))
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
