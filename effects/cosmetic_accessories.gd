extends Node2D
## Visual-only accessories using the actual animated sprite transform.
const MOTION := preload("res://effects/cosmetic_motion.gd")
const PAINTED := preload("res://art/painted_texture_source.gd")
const WING_MESH := preload("res://effects/painted_wing_mesh.gd")
const MAX_TRAIL := 24
const TRAIL_LIFE := 1.15

@export_group("Headpiece placement")
@export var head_anchor := Vector2(0.5,0.17)
@export var swing_head_anchor := Vector2(0.5,0.29)
@export_range(10.0,100.0,1.0) var headpiece_size := 38.0
@export var halo_height := 9.0
@export_group("Companion placement")
@export var companion_anchor := Vector2(0.5,0.47)
@export_range(10.0,100.0,1.0) var companion_size := 26.0
@export var companion_offset := Vector2(45.0,-8.0)
@export var companion_bob := 5.0
@export_group("Wings")
@export var wing_anchor := Vector2(0.5,0.45)
@export_range(20.0,180.0,1.0) var moth_wing_size := 95.0
@export_range(20.0,180.0,1.0) var nocturne_wing_size := 88.0
@export_group("Trail")
@export var trail_offset := Vector2(0,-12)
@export_range(0.2,2.0,0.05) var trail_lifetime := TRAIL_LIFE
@export_range(2.0,20.0,1.0) var trail_spacing := 7.0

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
var _wing_mesh: MeshInstance2D
var _wing_material: ShaderMaterial
var _lift := Vector2.ZERO
var _wing_id := ""
var _trail_id := ""
var _flap := Vector2(0.86,0.0)
var _lean := Vector2.ZERO
var _wing_size := Vector2.ZERO
var _motion_velocity := Vector2.ZERO
var _last_speed := Vector2.ZERO
var _air_impulse := 0.0
var _was_grounded := true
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
	if _wing_mesh==null:
		_wing_mesh = MeshInstance2D.new()
		_wing_mesh.name = "PaintedWingMesh"
		_wing_mesh.z_index = -1
		_wing_mesh.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		_wing_material = ShaderMaterial.new()
		_wing_material.shader = preload("res://effects/painted_wing.gdshader")
		_wing_mesh.material = _wing_material
		add_child(_wing_mesh)
		_configure_wings()

func set_motion(speed: Vector2, grounded: bool) -> void:
	if grounded!=_grounded:
		_air_impulse = -0.10 if grounded else 0.14
	_motion_velocity = speed
	_grounded = grounded

func set_look(head_instance: Dictionary, companion_instance: Dictionary, wing_instance: Dictionary = {}, trail_instance: Dictionary = {}) -> void:
	_head_id = str(head_instance.get("id",""))
	_wing_id = str(wing_instance.get("id",""))
	_trail_id = str(trail_instance.get("id",""))
	head = Cosmetics.look_texture(_head_id) if not head_instance.is_empty() and Cosmetics.cosmetic_art_available(_head_id) else null
	companion = Cosmetics.look_texture(str(companion_instance.get("id",""))) if not companion_instance.is_empty() and Cosmetics.cosmetic_art_available(str(companion_instance.get("id",""))) else null
	wings = Cosmetics.look_texture(_wing_id) if not wing_instance.is_empty() and Cosmetics.cosmetic_art_available(_wing_id) else null
	trail = Cosmetics.look_texture(_trail_id) if not trail_instance.is_empty() and Cosmetics.cosmetic_art_available(_trail_id) else null
	head_tint = Cosmetics.look_tint(head_instance)
	companion_tint = Cosmetics.look_tint(companion_instance)
	wings_tint = Cosmetics.look_tint(wing_instance)
	trail_tint = Cosmetics.look_tint(trail_instance)
	_trail_points.clear()
	_has_sample = false
	_sample_time = 0.0
	_flap = Vector2(0.86,0.0)
	_lean = Vector2.ZERO
	_lift = Vector2.ZERO
	_last_speed = _motion_velocity
	_air_impulse = 0.0
	_was_grounded = _grounded
	_particle_tex = PAINTED.particle(_trail_id) if trail!=null else null
	if _particle_tex==null:
		_particle_tex = trail
	_configure_wings()
	set_process(head!=null or companion!=null or wings!=null or trail!=null)
	queue_redraw()

func _configure_wings() -> void:
	if _wing_mesh==null:
		return
	_wing_mesh.visible = wings!=null
	_wing_mesh.texture = wings
	if wings==null:
		_wing_mesh.mesh = null
		return
	_wing_size = wings.get_size()
	# Measured from the installed painted designs. A stationary clasp is
	# preserved at the mesh root, while the outer feathers/membranes bend.
	var pivot_y := 0.34 if _wing_id=="wings_nocturne" else 0.46
	_wing_mesh.mesh = WING_MESH.build(pivot_y)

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
	if alpha<0.7:
		_air_impulse = 0.0
		_last_speed = Vector2.ZERO
	if _wing_mesh!=null and wings!=null:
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
	var dt := clampf(delta,0.001,0.10)
	var acceleration := (speed-_last_speed)/dt
	_last_speed = speed
	if grounded!=_was_grounded:
		_air_impulse = -0.10 if grounded else 0.14
	_was_grounded = grounded
	_air_impulse = move_toward(_air_impulse,0.0,dt*0.48)
	var target := MOTION.wing_target(speed,grounded,pale,_clock)+_air_impulse
	_flap = MOTION.spring(_flap,clampf(target,0.52,1.14),dt,92.0 if pale else 47.0,14.0 if pale else 11.0)
	var drag := clampf(-speed.x/850.0-acceleration.x/18000.0,-0.27,0.27)
	_lean = MOTION.spring(_lean,drag,dt,68.0 if pale else 42.0,13.0)
	var lift_target := clampf(-speed.y/3000.0-acceleration.y/22000.0,-0.18,0.18) if not grounded else 0.0
	_lift = MOTION.spring(_lift,lift_target,dt,65.0 if pale else 38.0,11.0)
	var anchor := _frame_point(wing_anchor,Vector2(0,-57))
	var body_angle := _sprite.rotation if is_instance_valid(_sprite) else 0.0
	var extent := moth_wing_size if pale else nocturne_wing_size
	_wing_mesh.position = anchor
	_wing_mesh.rotation = body_angle
	_wing_mesh.scale = Vector2(extent,extent*_wing_size.y/maxf(_wing_size.x,1.0))*factor
	_wing_mesh.modulate = Color(Color.WHITE.lerp(wings_tint,0.32),0.92*alpha)
	_wing_material.set_shader_parameter("spread",clampf(_flap.x,0.52,1.14))
	_wing_material.set_shader_parameter("drag",_lean.x)
	_wing_material.set_shader_parameter("lift",_lift.x)
	_wing_material.set_shader_parameter("flutter",sin(_clock*(5.2 if pale else 2.6))*(0.035 if pale else 0.015))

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
	var at := to_global(trail_offset)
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
	if _sample_time>=0.045 and at.distance_to(_last_sample)>=trail_spacing and movement.length()>12.0:
		_sample_time = 0.0
		_serial = (_serial+1)%10000
		var mote := Mote.new()
		var phase := float(_serial)*2.399963
		mote.phase = phase
		mote.at = at+Vector2(sin(phase)*5.0,cos(phase)*5.0)
		mote.speed = -movement*0.09+Vector2(sin(phase)*15.0,(-12.0 if rose else -24.0)+cos(phase)*9.0)
		mote.duration = trail_lifetime+(0.20 if not rose else 0.0)+sin(phase)*0.15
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
			var dims := _particle_tex.get_size()
			var extent := dims/maxf(dims.x,dims.y)*mote.extent*factor*(0.78+0.30*sin(progress*PI))
			draw_set_transform(to_local(mote.at),mote.angle)
			draw_texture_rect(_particle_tex,Rect2(-extent*0.5,extent),false,Color(Color.WHITE.lerp(trail_tint,0.44),life*shimmer*0.78))
		draw_set_transform(Vector2.ZERO)
	if head!=null:
		var uv := head_anchor
		if is_instance_valid(_sprite) and String(_sprite.animation).begins_with("hook_swing"):
			uv = swing_head_anchor
		var at := _frame_point(uv,Vector2(0,-96))
		var dims := head.get_size()
		var extent := dims/maxf(1.0,maxf(dims.x,dims.y))*headpiece_size*factor
		if _head_id.begins_with("halo_"):
			at.y -= halo_height*factor
		# Preserve painted values instead of crushing black lace into a flat tint.
		draw_texture_rect(head,Rect2(at-extent*0.5,extent),false,Color.WHITE.lerp(head_tint,0.28))
	if companion!=null:
		var at := _frame_point(companion_anchor,Vector2(0,-62))+Vector2(-float(facing)*companion_offset.x,companion_offset.y+sin(_clock*2.0)*companion_bob)*factor
		var dims := companion.get_size()
		var extent := dims/maxf(1.0,maxf(dims.x,dims.y))*companion_size*factor
		draw_texture_rect(companion,Rect2(at-extent*0.5,extent),false,Color.WHITE.lerp(companion_tint,0.30))
