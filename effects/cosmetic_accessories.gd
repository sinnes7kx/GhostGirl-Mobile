extends Node2D
## Visual-only accessories using the actual animated sprite transform.
const MOTION := preload("res://effects/cosmetic_motion.gd")
const PAINTED := preload("res://art/painted_texture_source.gd")
const ATLASES := preload("res://player/animation_atlases.gd")
const WING_MESH := preload("res://effects/painted_wing_mesh.gd")
const DRIFTING := preload("res://effects/drifting_piece.gd")
const HEAD_LIGHT := preload("res://effects/headpiece_light.gdshader")
const HEAD_WRAP := preload("res://effects/head_wrap.gd")
## Modelled on her own head by tools/character/full_model/head_pieces.py: the crown of her head is the
## middle of the picture and `MODELLED_SIZE` its width in world pixels, so they need no offset.
const MODELLED_SIZE := 37.2
## How the head of each figure differs from the first girl's, which every headpiece was made for:
## size, and how far its crown lies towards her face (model units).
const HEADS := {"two_legs": {"size": 0.89, "forward": -0.022}}
## behind: drawn behind her. halo: light around it. sweep: the gleam that runs over it. twinkle: sparks on its bright spots.
const MODELLED := {
	"tiara_moon_pearl": {"halo": 0.35, "sweep": 0.75, "twinkle": 1.0},
	"halo_crescent_stars": {"behind": true, "halo": 1.0, "sweep": 0.45, "twinkle": 0.9},
	"horns_silver_imp": {"halo": 0.0, "sweep": 0.45, "twinkle": 0.25},
	"comb_black_rose": {"halo": 0.0, "sweep": 0.25, "twinkle": 0.7},
	"bow_moon_satin": {"halo": 0.0, "sweep": 0.55, "twinkle": 0.0},
	"horns_ember": {"halo": 0.0, "sweep": 0.45, "twinkle": 0.25},
	"tiara_frost": {"halo": 0.35, "sweep": 0.75, "twinkle": 1.0},
	"comb_blush_garden": {"halo": 0.0, "sweep": 0.45, "twinkle": 0.25},
	"crown_bramble_ruby": {"halo": 0.35, "sweep": 0.75, "twinkle": 1.0},
	"horns_violet_reaper": {"halo": 0.35, "sweep": 0.75, "twinkle": 1.0},
	"horns_prism": {"halo": 0.35, "sweep": 0.75, "twinkle": 1.0},
	"clockwork_crown": {"halo": 0.35, "sweep": 0.75, "twinkle": 1.0},
	"horns_black_imp_horns": {"halo": 0.0, "sweep": 0.45, "twinkle": 0.25},
	"horns_night_horns": {"halo": 0.0, "sweep": 0.45, "twinkle": 0.25},
	"tiara_sky_tiara": {"halo": 0.35, "sweep": 0.75, "twinkle": 1.0},
}
## Trails of several pieces (tools/draw_trails.py): four that float, a glint and a speck of dust.
## falling: they sink like petals. upright: these keep the right way up.
const STREAMS := {
	"trail_crimson_petals": {"falling": true},
	"trail_violet_petals": {"falling": true},
	"trail_prism_stardust": {"falling": false},
	"trail_golden_hours": {"upright": [1, 3]},
}
## Which piece comes after which, and how large each one is.
const STREAM_ORDER := [0, 5, 4, 1, 5, 2, 4, 5, 3, 5]
const STREAM_SIZES := [14.0, 14.0, 14.0, 14.0, 13.0, 7.0]
const PETALS := 0.74          ## petals against the other pieces of a trail
const MAX_TRAIL := 24
const MAX_STREAM := 40
const TRAIL_LIFE := 1.15

@export_group("Companion placement")
@export_range(10.0,100.0,1.0) var companion_size := 26.0
@export var companion_offset := Vector2(45.0,-8.0)
@export var companion_bob := 5.0
@export_group("Wings")
## World pixels from between her shoulder blades, turning with her back.
@export var wing_offset := Vector2.ZERO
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
	var piece := 0
var head: Texture2D
var companion: Texture2D
var _companion_shine: Dictionary = {}
var _trail_shine: Dictionary = {}
var _companion_cells := Vector2i.ONE
var _companion_own_size := 0.0
var _drifting: Sprite2D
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
var _pieces: Array[Texture2D] = []
var _last_sample := Vector2.ZERO
var _has_sample := false
var _head_id := ""
var _head_piece: Sprite2D
var _head_wraps: Array[MeshInstance2D] = []   ## a ring or veil: what is behind her and what is in front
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

## A pet drawn from all round: it looks the way she goes, sways a little, and now and then turns once about itself.
## The part of its picture to show, as a share of the whole.
static func pet_cell(cells: Vector2i, clock: float, way: int) -> Rect2:
	var count := cells.x*cells.y
	var turn := 25.0*way+18.0*sin(clock*0.8)+360.0*smoothstep(7.4,9.0,fposmod(clock,9.0))
	var i := posmod(roundi((28.0-turn)*count/360.0),count)
	return Rect2(Vector2(i%cells.x,i/cells.x)/Vector2(cells),Vector2.ONE/Vector2(cells))

func set_look(head_instance: Dictionary, companion_instance: Dictionary, wing_instance: Dictionary = {}, trail_instance: Dictionary = {}) -> void:
	_head_id = str(head_instance.get("id",""))
	_wing_id = str(wing_instance.get("id",""))
	_trail_id = str(trail_instance.get("id",""))
	head = Cosmetics.wearable_texture(_head_id)
	companion = Cosmetics.wearable_texture(str(companion_instance.get("id","")))
	_companion_shine = Cosmetics.shine(str(companion_instance.get("id",""))) if companion!=null else {}
	_trail_shine = Cosmetics.shine(_trail_id)
	_companion_cells = Cosmetics.cells(str(companion_instance.get("id","")))
	_companion_own_size = float(Cosmetics.item(str(companion_instance.get("id",""))).get("size",0.0))
	if _drifting!=null:
		_drifting.hide()
	wings = Cosmetics.wearable_texture(_wing_id)
	trail = Cosmetics.wearable_texture(_trail_id)
	head_tint = Cosmetics.look_tint(head_instance)
	_configure_head()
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
	_pieces = PAINTED.pieces(_trail_id) if trail!=null and STREAMS.has(_trail_id) else ([] as Array[Texture2D])
	_configure_wings()
	set_process(head!=null or companion!=null or wings!=null or trail!=null)
	queue_redraw()

func _configure_head() -> void:
	for part in _head_wraps:
		part.hide()
	if head!=null and HEAD_WRAP.has(_head_id):
		while _head_wraps.size()<2:
			var half := MeshInstance2D.new()
			half.name = "HeadFront" if _head_wraps.size()==1 else "HeadBack"
			half.z_index = _head_wraps.size()-1
			half.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			add_child(half)
			_head_wraps.append(half)
		for near in 2:
			_head_wraps[near].mesh = HEAD_WRAP.flat(_head_id,head.get_size(),near==1)
			_head_wraps[near].texture = head
			_head_wraps[near].show()
		_place_head()
	if head==null or not MODELLED.has(_head_id):
		if _head_piece!=null:
			_head_piece.hide()
		return
	if _head_piece==null:
		_head_piece = Sprite2D.new()
		_head_piece.name = "Headpiece"
		_head_piece.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		var own := ShaderMaterial.new()
		own.shader = HEAD_LIGHT
		_head_piece.material = own
		add_child(_head_piece)
	var look: Dictionary = MODELLED[_head_id]
	_head_piece.texture = head
	_head_piece.z_index = -1 if look.get("behind",false) else 0
	for part in ["halo","sweep","twinkle"]:
		(_head_piece.material as ShaderMaterial).set_shader_parameter(part,look[part])
	DRIFTING.apply(_head_piece.material as ShaderMaterial,Cosmetics.shine(_head_id))
	_head_piece.show()
	_place_head()

func _place_head() -> void:
	var anchor := _anchor("head",Vector2.ZERO,Vector2(0,-92))
	var side := -1.0 if is_instance_valid(_sprite) and _sprite.flip_h else 1.0
	var own := head_of(ATLASES.figure_of(_sprite) if is_instance_valid(_sprite) else "")
	var factor := _body_scale()
	# Her face looks 55 degrees to the side on her sheets.
	anchor.origin += anchor.x*side*float(own.forward)*sin(deg_to_rad(HEAD_WRAP.TURNED))*HEAD_WRAP.UNIT*factor
	if HEAD_WRAP.has(_head_id):
		for near in 2:
			# Preserve painted values instead of crushing black lace into a flat tint. What is further off is a little darker.
			_head_wraps[near].transform = Transform2D(anchor.get_rotation(),Vector2(side,1.0)*factor*float(own.size),0.0,anchor.origin)
			_head_wraps[near].self_modulate = Color(Color.WHITE.lerp(head_tint,0.28)*(1.0 if near==1 else 0.78),self_modulate.a)
		return
	var size := MODELLED_SIZE*float(own.size)*factor/maxf(1.0,float(head.get_width()))
	_head_piece.transform = Transform2D(anchor.get_rotation(),Vector2(size*side,size),0.0,anchor.origin)
	_head_piece.self_modulate = Color(Color.WHITE.lerp(head_tint,0.55),self_modulate.a)

static func head_of(figure: String) -> Dictionary:
	return HEADS.get(figure,{"size":1.0,"forward":0.0})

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

## Position and lean of a sheet attachment point ("head" or "back"), following her every cell.
func _anchor(kind: String, offset: Vector2, fallback: Vector2) -> Transform2D:
	if not is_instance_valid(_sprite) or _sprite.sprite_frames==null:
		return Transform2D(0.0,fallback)
	var side := -1.0 if _sprite.flip_h else 1.0
	var lean := float(ATLASES.values(_sprite,kind)[2])*side+_sprite.rotation
	var at := to_local((_sprite.get_parent() as CanvasItem).get_global_transform()*ATLASES.point(_sprite,kind))
	return Transform2D(lean,at+Vector2(offset.x*side,offset.y).rotated(lean)*_body_scale())

func _body_scale() -> float:
	if not is_instance_valid(_sprite):
		return 1.0
	return clampf(_sprite.global_transform.y.length()/maxf(global_transform.y.length(),0.001)/ATLASES.ART_SCALE,0.45,3.0)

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
	if head!=null and (MODELLED.has(_head_id) or HEAD_WRAP.has(_head_id)):
		_place_head()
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
	var anchor := _anchor("back",wing_offset,Vector2(0,-71))
	var extent := moth_wing_size if pale else nocturne_wing_size
	_wing_mesh.position = anchor.origin
	_wing_material.set_shader_parameter("profile_facing", -1.0 if facing<0 else 1.0)
	_wing_mesh.rotation = anchor.get_rotation()
	_wing_mesh.scale = Vector2(extent,extent*_wing_size.y/maxf(_wing_size.x,1.0))*factor
	_wing_mesh.modulate = Color(Color.WHITE.lerp(wings_tint,0.32),0.92*alpha)
	_wing_material.set_shader_parameter("spread",clampf(_flap.x,0.52,1.14))
	_wing_material.set_shader_parameter("drag",_lean.x)
	_wing_material.set_shader_parameter("lift",_lift.x)
	_wing_material.set_shader_parameter("flutter",sin(_clock*(5.2 if pale else 2.6))*(0.035 if pale else 0.015))

func _update_trail(delta: float, alpha: float) -> void:
	var dt := minf(delta,0.10)
	var stream: Dictionary = STREAMS.get(_trail_id,{})
	var rose: bool = _trail_id=="trail_rose_petals" or stream.get("falling",false)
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
	if _sample_time>=0.045 and at.distance_to(_last_sample)>=trail_spacing*(1.0 if stream.is_empty() else 0.65) and movement.length()>12.0:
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
		mote.extent = (13.0*PETALS if rose else 10.0)+sin(phase)*(2.0 if rose else 3.0)
		if not stream.is_empty():
			mote.piece = STREAM_ORDER[_serial%STREAM_ORDER.size()]
			mote.extent = STREAM_SIZES[mote.piece]*(1.0+sin(phase)*0.2)*(PETALS if rose else 1.0)
			if mote.piece>=4 or mote.piece in stream.get("upright",[]):
				mote.angle = sin(phase)*0.2
				mote.spin = 0.0
		_trail_points.append(mote)
		_last_sample = at
		if _trail_points.size()>(MAX_TRAIL if stream.is_empty() else MAX_STREAM):
			_trail_points.pop_front()

func _draw() -> void:
	var factor := _body_scale()
	if _particle_tex!=null:
		var rainbow := float(_trail_shine.get("drift",0.0))
		var living := int(_trail_shine.get("living",0))
		for mote: Mote in _trail_points:
			var picture := _particle_tex if _pieces.is_empty() else _pieces[mote.piece]
			var progress := clampf(mote.age/mote.duration,0.0,1.0)
			var life := smoothstep(0.0,0.10,progress)*(1.0-smoothstep(0.35,1.0,progress))
			var shimmer := 1.0 if _trail_id=="trail_rose_petals" or (not _pieces.is_empty() and mote.piece<4) else 0.68+0.32*sin(mote.age*9.0+mote.phase)
			var dims := picture.get_size()
			var extent := dims/maxf(dims.x,dims.y)*mote.extent*factor*(0.78+0.30*sin(progress*PI))
			draw_set_transform(to_local(mote.at),mote.angle)
			var paint := Color.WHITE.lerp(trail_tint,0.44)
			if rainbow>0.0:
				paint *= Color.from_hsv(fposmod(mote.age*0.45-_clock/rainbow+mote.phase*0.13,1.0),0.55,1.0)
			elif living==Cosmetics.LIVING.flame:
				# An ember: nearly white when it leaves her, then its own colour, then ash.
				paint = (paint*1.5).lerp(paint*Color(_trail_shine.living_light),smoothstep(0.05,0.40,progress)).lerp(paint*Color("6a5470"),smoothstep(0.55,0.95,progress))
			elif living==Cosmetics.LIVING.clockwork:
				# All of them flash together, once for every tick.
				paint = paint.lerp(_trail_shine.living_light as Color,0.4)*(0.88+0.9*exp(-fposmod(_clock*2.0,1.0)*5.0))
			draw_texture_rect(picture,Rect2(-extent*0.5,extent),false,Color(paint,life*shimmer*(0.78 if _pieces.is_empty() else 0.95)))
		draw_set_transform(Vector2.ZERO)
	if head!=null and not MODELLED.has(_head_id) and not HEAD_WRAP.has(_head_id):
		var anchor := _anchor("head",Vector2(0,6),Vector2(0,-92))
		var dims := head.get_size()
		var extent := dims/maxf(1.0,maxf(dims.x,dims.y))*38.0*factor
		draw_set_transform(anchor.origin,anchor.get_rotation())
		# Preserve painted values instead of crushing black lace into a flat tint.
		draw_texture_rect(head,Rect2(-extent*0.5,extent),false,Color.WHITE.lerp(head_tint,0.28))
		draw_set_transform(Vector2.ZERO)
	if companion!=null:
		var at := Vector2(0,-56)*factor+Vector2(-float(facing)*companion_offset.x,companion_offset.y+sin(_clock*2.0)*companion_bob)*factor
		var dims := companion.get_size()
		var extent := dims/maxf(1.0,maxf(dims.x,dims.y))*companion_size*factor
		var tint := Color.WHITE.lerp(companion_tint,0.30)
		var part := Rect2(Vector2.ZERO,dims)
		if _companion_cells!=Vector2i.ONE:
			part = pet_cell(_companion_cells,_clock,facing)
			part = Rect2(part.position*dims,part.size*dims)
			extent = Vector2.ONE*_companion_own_size*factor
		if not _companion_shine.is_empty():
			if _drifting==null:
				_drifting = DRIFTING.new()
				add_child(_drifting)
			_drifting.lay(companion,Rect2(-extent*0.5,extent),at,0.0,Color(tint,self_modulate.a),_companion_shine,part)
		else:
			draw_texture_rect_region(companion,Rect2(at-extent*0.5,extent),part,tint)
