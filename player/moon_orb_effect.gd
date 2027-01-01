extends Node2D
## All ranged mechanisms respond only to actual swept projectile contact.
const SPEED := 800.0
const MAX_RANGE := 720.0
const TARGET_RADIUS := 25.0
const IMPACT_TIME := 0.64
const GLOW := preload("res://art/effects/moon_glow.tres")
const SPARKS := preload("res://effects/spark_burst.gd")
const DRIFTING := preload("res://effects/drifting_piece.gd")
const MAX_TRAIL_POINTS := 36
@export var moon_tint := Color("c6afff")
@export_range(0.1,0.6,0.01) var trail_seconds := 0.26
@export_range(0.25,2.0,0.05) var effect_scale := 1.0
@export_range(0.0,1.0,0.05) var glow_strength := 0.85
var _trail: Array[Vector2] = []
var _trail_age: Array[float] = []
var _launch_point := Vector2.ZERO
var _launch_set := false
var _visual_age := 0.0
var cosmetic_style := ""
var _painted_spell: Texture2D
var _spin := 0.0   ## turns a second in radians for a round spell; the others point where they fly
var _painted_petal: Texture2D
var _painted_dust: Texture2D
const PAINTED := preload("res://art/painted_texture_source.gd")
@export var flight_speed := SPEED
@export var travel_range := MAX_RANGE
@export var hit_radius := TARGET_RADIUS
var direction := 1
var aim_axis := Vector2.ZERO

func _axis() -> Vector2:
	return aim_axis.normalized() if not aim_axis.is_zero_approx() else Vector2(float(direction),0.0)
var _distance := 0.0
var _age := 0.0
var _impact := false
var _accepted := false
var _impact_age := 0.0

func _physics_process(delta: float) -> void:
	_visual_age += delta
	if not _launch_set:
		_painted_spell = PAINTED.world(cosmetic_style) if not cosmetic_style.is_empty() else null
		if cosmetic_style=="glow_rose_spark":
			_painted_petal = PAINTED.particle("trail_rose_petals")
		_spin = 2.0 if cosmetic_style=="glow_rose_spark" else float(Cosmetics.item(cosmetic_style).get("spin",0.0))
		material = DRIFTING.paint(Cosmetics.drift(cosmetic_style))
		if cosmetic_style=="glow_pale_wisp" or (_spin!=0.0 and _painted_petal==null):
			_painted_dust = PAINTED.particle("trail_moon_dust")
		_launch_point = global_position
		_launch_set = true
		_record_trail(global_position)
	for i in range(_trail_age.size()-1,-1,-1):
		_trail_age[i] += delta
		if _trail_age[i]>=trail_seconds:
			_trail_age.remove_at(i)
			_trail.remove_at(i)
	if _impact:
		_impact_age += delta
		if _impact_age >= IMPACT_TIME:
			queue_free()
		queue_redraw()
		return
	_age += delta
	var axis := _axis()
	var start := global_position
	var step := minf(flight_speed * delta, travel_range - _distance)
	var finish := start + axis * step
	var ray := PhysicsRayQueryParameters2D.create(start,finish,1)
	var wall := get_world_2d().direct_space_state.intersect_ray(ray)
	var available := step
	if not wall.is_empty():
		var wall_point: Vector2 = wall.position
		available = start.distance_to(wall_point)
	var target: Node2D = null
	var contact := available
	for node in get_tree().get_nodes_in_group("moon_orb_target"):
		var rune := node as Node2D
		if not is_instance_valid(rune) or rune.get_parent()!=get_parent() or not rune.is_visible_in_tree():
			continue
		if not rune.has_method("receive_moonlight") or not rune.has_method("can_receive_moonlight") or not bool(rune.call("can_receive_moonlight")):
			continue
		var aim := rune.global_position
		if rune.has_method("moonlight_target_position"):
			aim = rune.call("moonlight_target_position")
		var offset := aim - start
		var lateral := offset.dot(axis.orthogonal())
		if absf(lateral)>hit_radius:
			continue
		var extent := sqrt(maxf(0.0,hit_radius*hit_radius-lateral*lateral))
		var along := offset.dot(axis)
		if along + extent < 0.0:
			continue
		var entry := maxf(0.0,along-extent)
		if entry <= contact and (wall.is_empty() or entry < available):
			contact = entry
			target = rune
	global_position = start + axis * contact
	_distance += contact
	_record_trail(global_position)
	if target != null:
		_accepted = bool(target.call("receive_moonlight"))
		GameplayFeedback.play_at(self,"spell_hit" if _accepted else "spell_miss",global_position,1.0,false)
		_impact = true
		if _accepted:
			SPARKS.strike(get_parent(),global_position,axis,moon_tint.lerp(Color.WHITE,0.25),0.55)
			var player := get_parent().get_node_or_null("Player")
			if player is Player:
				(player as Player).kick_camera(axis,0.7)
	elif not wall.is_empty() and _pass_glass(axis):
		pass
	elif not wall.is_empty() or _distance >= travel_range - 0.01:
		# Legacy rooms may activate via the cast-release signal: don't add a
		# misleading failed-rune sound where no projectile targets exist.
		for node in get_tree().get_nodes_in_group("moon_orb_target"):
			if node.get_parent()==get_parent():
				GameplayFeedback.play_at(self,"spell_miss",global_position,0.65,false)
				break
		_impact = true
	queue_redraw()

## Follow an open doorway and keep flying on the other side.
func _pass_glass(axis: Vector2) -> bool:
	var pane := LookingGlass.at_contact(get_parent(), global_position, axis)
	if pane == null:
		return false
	var out := pane.carry_point(global_position)
	aim_axis = pane.carry_direction(axis).normalized()
	global_position = out
	reset_physics_interpolation()
	_trail.clear()
	_trail_age.clear()
	return true

# Cosmetic samples track the actual swept projectile, not a projected path.
func _record_trail(at: Vector2) -> void:
	if not _trail.is_empty() and _trail.back().distance_squared_to(at)<0.04:
		return
	_trail.append(at)
	_trail_age.append(0.0)
	if _trail.size()>MAX_TRAIL_POINTS:
		_trail.pop_front()
		_trail_age.pop_front()

func _life(index: int) -> float:
	var t := clampf(1.0-_trail_age[index]/trail_seconds,0.0,1.0)
	return t*t

func _glow(at: Vector2, dimensions: Vector2, tint: Color, strength: float) -> void:
	draw_texture_rect(GLOW,Rect2(at-dimensions*0.5,dimensions),false,Color(tint,clampf(strength*glow_strength,0.0,1.0)))

func _ribbon(width: float,tint: Color,opacity: float) -> void:
	var normal := _axis().orthogonal()
	for i in range(_trail.size()-1):
		var a := to_local(_trail[i])
		var b := to_local(_trail[i+1])
		var fa := _life(i)
		var fb := _life(i+1)
		var wa := width*sqrt(fa)*effect_scale
		var wb := width*sqrt(fb)*effect_scale
		var ca := Color(tint,opacity*fa*glow_strength)
		var cb := Color(tint,opacity*fb*glow_strength)
		# Two gradient strips: soft center and transparent outer edges.
		draw_polygon(PackedVector2Array([a,a+normal*wa,b+normal*wb,b]),PackedColorArray([ca,Color(tint,0),Color(tint,0),cb]))
		draw_polygon(PackedVector2Array([a-normal*wa,a,b,b-normal*wb]),PackedColorArray([Color(tint,0),ca,cb,Color(tint,0)]))

func _draw_trail() -> void:
	if _trail.size()<2:
		return
	var rose := cosmetic_style=="glow_rose_spark"
	var wisp := cosmetic_style=="glow_pale_wisp"
	_ribbon(29.0 if wisp else 24.0,moon_tint,0.16)
	_ribbon(8.0 if rose else 11.0,moon_tint,0.40)
	_ribbon(2.2 if wisp else 3.2,Color("f1e9ff"),0.76)
	if _painted_petal!=null or _painted_dust!=null:
		var texture: Texture2D = _painted_petal if rose else _painted_dust
		for i in range(0,_trail.size(),4):
			var t := clampf(_trail_age[i]/trail_seconds,0.0,1.0)
			var drift := Vector2(sin(float(i)*2.399)*t*15.0,t*t*(16.0 if rose else -13.0))
			var at := to_local(_trail[i])+drift*effect_scale
			var dims := texture.get_size()
			var extent := dims/maxf(dims.x,dims.y)*(9.0+10.0*t)*effect_scale
			draw_set_transform(at,float(i)*2.399+t*(1.8 if rose else 0.5))
			draw_texture_rect(texture,Rect2(-extent*0.5,extent),false,Color(Color.WHITE.lerp(moon_tint,0.35),(1.0-t)*(1.0-t)*0.70))
		draw_set_transform(Vector2.ZERO)
	# Sparse, suspended stardust with a slow outward drift.
	for i in range(0,_trail.size(),3):
		var life := _life(i)
		var side := sin(float(i)*2.399+_visual_age*3.0)*11.0*(1.0-life)
		var at := to_local(_trail[i])+_axis().orthogonal()*side*effect_scale
		_glow(at,Vector2.ONE*(6.0+5.0*life)*effect_scale,moon_tint,life*0.56)

func _draw_launch() -> void:
	if not _launch_set or _visual_age>0.24:
		return
	var t := _visual_age/0.24
	var life := (1.0-t)*(1.0-t)
	var at := to_local(_launch_point)
	_glow(at,Vector2.ONE*(46.0+38.0*t)*effect_scale,moon_tint,0.42*life)
	draw_arc(at,(9.0+23.0*t)*effect_scale,0.0,TAU,48,Color("eee3ff",0.26*life*glow_strength),1.2,true)
	if _painted_spell!=null:
		var extent := Vector2.ONE*(26.0+38.0*t)*effect_scale
		draw_set_transform(at,t*0.8)
		draw_texture_rect(_painted_spell,Rect2(-extent*0.5,extent),false,Color(Color.WHITE.lerp(moon_tint,0.30),life*0.55))
		draw_set_transform(Vector2.ZERO)

func _draw_impact() -> void:
	var t := clampf(_impact_age/IMPACT_TIME,0.0,1.0)
	var life := (1.0-t)*(1.0-t)
	var spread := 1.0-exp(-t*5.0)
	var ink := moon_tint if _accepted else Color("aaa2bf")
	var scale_fx := effect_scale*(1.0 if _accepted else 0.48)
	_glow(Vector2.ZERO,Vector2.ONE*(75.0+140.0*spread)*scale_fx,ink,(0.68 if _accepted else 0.27)*life)
	_glow(Vector2.ZERO,Vector2.ONE*(28.0+38.0*spread)*scale_fx,Color("fff4ff"),(0.93 if _accepted else 0.36)*life)
	if _accepted:
		# A broad pulse with a fine silver rim, then a smaller echo.
		var radius := (9.0+53.0*spread)*scale_fx
		draw_arc(Vector2.ZERO,radius,0.0,TAU,64,Color(ink,0.16*life*glow_strength),5.0,true)
		draw_arc(Vector2.ZERO,radius,0.0,TAU,64,Color("f4eaff",0.65*life*glow_strength),1.35,true)
		draw_arc(Vector2.ZERO,(6.0+30.0*spread)*scale_fx,0.0,TAU,48,Color(ink,0.34*life*glow_strength),1.0,true)
	if _painted_spell!=null:
		var rose := cosmetic_style=="glow_rose_spark"
		var texture: Texture2D = _painted_petal if rose else _painted_dust
		if texture!=null:
			var count := 8 if _accepted else 3
			for i in count:
				var angle := float(i)*TAU/float(count)+0.4
				var at := Vector2.from_angle(angle)*(7.0+spread*48.0)*scale_fx+Vector2(0,t*t*(17.0 if rose else -20.0))*scale_fx
				var dims := texture.get_size()
				var extent := dims/maxf(dims.x,dims.y)*(12.0+4.0*sin(float(i)*1.9))*scale_fx
				draw_set_transform(at,angle+t*(2.5 if rose else 0.65))
				draw_texture_rect(texture,Rect2(-extent*0.5,extent),false,Color(Color.WHITE.lerp(ink,0.30),life*0.80))
			draw_set_transform(Vector2.ZERO)
	for i in (12 if _accepted else 5):
		var angle := float(i)*2.399963
		var axis := Vector2.from_angle(angle)
		var distance := (8.0+spread*(28.0+float(i%4)*10.0))*scale_fx
		var at := axis*distance+Vector2(0,-12.0*t*t)*scale_fx
		var mote := (4.0+float(i%3)*2.0)*scale_fx
		_glow(at,Vector2.ONE*mote*2.7,ink,0.60*life)
		_glow(at,Vector2.ONE*mote,Color("fff1ff"),0.92*life)

func _draw() -> void:
	_draw_trail()
	_draw_launch()
	if _impact:
		_draw_impact()
		return
	# Elongated luminous wisp, pearl-white center and cool violet penumbra.
	draw_set_transform(Vector2.ZERO,_axis().angle())
	var pulse := 0.94+0.06*sin(_age*11.0)
	_glow(Vector2(-4,0)*effect_scale,Vector2(72,49)*effect_scale,moon_tint,0.75*pulse)
	_glow(Vector2(-2,0)*effect_scale,Vector2(39,23)*effect_scale,moon_tint,0.95)
	_glow(Vector2(2,0)*effect_scale,Vector2(22,13)*effect_scale,Color("fff3ff"),1.0)
	_glow(Vector2(4,0)*effect_scale,Vector2(10,8)*effect_scale,Color.WHITE,1.0)
	if _painted_spell!=null:
		var rose := cosmetic_style=="glow_rose_spark"
		var extent := Vector2(55.0,55.0)*effect_scale*(0.95+0.07*sin(_age*9.0))
		if _spin==0.0:
			extent.y *= 1.18+0.12*sin(_age*10.0)
		draw_set_transform(Vector2.ZERO,_age*_spin if _spin!=0.0 else _axis().angle()+PI*0.5+sin(_age*7.0)*0.10)
		draw_texture_rect(_painted_spell,Rect2(-extent*0.5,extent),false,Color(Color.WHITE.lerp(moon_tint,0.25),0.94))
		if rose and _painted_petal!=null:
			for i in 4:
				var angle := float(i)*TAU/4.0+_age*5.0
				var at := Vector2.from_angle(angle)*20.0*effect_scale
				var dims := _painted_petal.get_size()
				var petal_size := dims/maxf(dims.x,dims.y)*10.0*effect_scale
				draw_set_transform(at,angle+PI*0.5)
				draw_texture_rect(_painted_petal,Rect2(-petal_size*0.5,petal_size),false,Color(Color.WHITE.lerp(moon_tint,0.25),0.84))
	elif cosmetic_style=="glow_rose_spark":
		for i in 5:
			var petal := Vector2.from_angle(float(i)*TAU/5.0+_visual_age*3.0)*10.0*effect_scale
			_glow(petal,Vector2(8,5)*effect_scale,moon_tint,0.8)
	elif cosmetic_style=="glow_pale_wisp":
		for side in [-1.0,1.0]:
			_glow(Vector2(-12.0,side*(7.0+sin(_visual_age*6.0)*2.0))*effect_scale,Vector2(28,6)*effect_scale,moon_tint,0.7)
	draw_set_transform(Vector2.ZERO)
