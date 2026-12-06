extends Node2D
## All ranged mechanisms respond only to actual swept projectile contact.
const SPEED := 800.0
const MAX_RANGE := 720.0
const TARGET_RADIUS := 25.0
const IMPACT_TIME := 0.32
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
	if target != null:
		_accepted = bool(target.call("receive_moonlight"))
		GameplayFeedback.play_at(self,"spell_hit" if _accepted else "spell_miss",global_position)
		_impact = true
	elif not wall.is_empty() or _distance >= travel_range - 0.01:
		# Legacy rooms may activate via the cast-release signal: don't add a
		# misleading failed-rune sound where no projectile targets exist.
		for node in get_tree().get_nodes_in_group("moon_orb_target"):
			if node.get_parent()==get_parent():
				GameplayFeedback.play_at(self,"spell_miss",global_position,0.65,false)
				break
		_impact = true
	queue_redraw()

func _draw() -> void:
	var ink := Color("e6ccff")
	if _impact:
		var t := clampf(_impact_age/IMPACT_TIME,0.0,1.0)
		var a := 1.0-t
		if not _accepted:
			ink = Color("aaa2bf")
		if _accepted:
			# Soft, layered moon-white bloom, stronger only on a real hit.
			for i in range(5,0,-1):
				draw_circle(Vector2.ZERO,7.0+float(i)*7.0+22.0*t,Color(ink,0.033*a*a))
			draw_circle(Vector2.ZERO,5.0+8.0*t,Color("fff0ff",0.48*a*a))
		draw_circle(Vector2.ZERO,9.0+25.0*t,Color(ink,0.12*a))
		draw_arc(Vector2.ZERO,8.0+30.0*t,0,TAU,36,Color(ink,a*0.42),1.2,true)
		for i in 5:
			var axis := Vector2.from_angle(float(i)*TAU/5.0)
			var p := axis*(6.0+t*(18.0+float(i%3)*6.0))
			var side := axis.orthogonal()
			draw_colored_polygon(PackedVector2Array([p+axis*4.0*a,p+side*2.0*a,p-axis*4.0*a,p-side*2.0*a]),Color(ink,a*0.52))
		return
	var back := -_axis()
	for i in 9:
		var fraction := float(i)/9.0
		var p := back*minf(_distance,float(i)*9.0)
		draw_circle(p,10.0*(1.0-fraction)+1.0,Color(0.65,0.47,0.95,0.10*(1.0-fraction)))
	for i in range(4,0,-1):
		draw_circle(Vector2.ZERO,8.0+float(i)*4.0,Color(0.73,0.65,1.0,0.045))
	draw_circle(Vector2.ZERO,8.0,Color("c7b2f6"))
	draw_circle(Vector2(-2,-2),5.0,Color("fff1ff"))
	draw_arc(Vector2.ZERO,12.0,0,TAU,32,Color(ink,0.8),1.2,true)
	for i in 4:
		var angle := _age*7.0+float(i)*TAU/4.0
		draw_circle(Vector2.from_angle(angle)*15.0,1.8,ink)
