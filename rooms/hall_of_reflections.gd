extends Room
## Compact two-floor reflection chamber. Moonlight starts in the sanctuary.
## Mirrors are rotated by the real moon spell. The beam reflects geometrically and is
## stopped by solid bodies; neither receiver is activated by a proximity shortcut.
const SOURCE := Vector2(180,900)
const MIRRORS := [Vector2(650,900), Vector2(650,410)]
const RECEIVERS := [Vector2(1200,410), Vector2(185,410)]
const MIRROR_HALF := 31.0
const RAY_LENGTH := 2400.0
const PRISM_CRADLE := Vector2(480,468)
const PRISM_TOLERANCE := 48.0
var prism_transmitting := false
var _prism_recovering := false
var _filtered_start := Vector2.ZERO
var orientations: Array[int] = [1, -1]
var beam := PackedVector2Array()
var first_powered := false
var sanctuary_powered := false
var active_receiver := -1
var _mirror_angles: Array[float] = [PI/4, -PI/4]
var _visual_time := 0.0
const OPTICS := preload("res://art/reflections/optics_source.gd")
var _art: Dictionary = {}
@onready var player: Player = $Player
@onready var gate: Gate = $Gate
@onready var lift: MoonLift = $EntryLift
@onready var watch: Node2D = $HiddenWatch
@onready var prism = $MoonPrism
@onready var prism_gate: Gate = $PrismGate

func _ready() -> void:
	super._ready()
	_art = OPTICS.load_set()
	for i in MIRRORS.size():
		add_spell_target(MIRRORS[i],_turn_mirror.bind(i),func() -> bool: return not is_solved)
	# Layer 4 is used exclusively by the optically open walkable grilles.
	player.collision_mask |= 8
	lift.powered = false
	add_lift_receivers(lift)

func _turn_mirror(index: int) -> void:
	orientations[index] *= -1
	queue_redraw()

func _physics_process(_delta: float) -> void:
	_recover_prism_if_lost()
	_trace_beam()
	_update_prism_filter()
	if active_receiver == 0 and not first_powered:
		first_powered = true
		lift.enable_lift()
		prism_gate.set_open(true)
		GameplayFeedback.play_at(self,"bridge",RECEIVERS[0],0.85)
	if active_receiver == 1 and first_powered and prism_transmitting and not sanctuary_powered:
		sanctuary_powered = true
		gate.set_open(true)
	watch.update_reveal(player, sanctuary_powered and watch.global_position.distance_to(player.global_position + Vector2(0,-40)) < 165.0)

func _recover_prism_if_lost() -> void:
	# A missed throw into the sanctuary or a shaft cannot strand the crystal.
	if not prism.freeze and not _prism_recovering and (prism.global_position.y > 565.0 or prism.global_position.y < 80.0 or prism.global_position.x < 0.0 or prism.global_position.x > float(bounds.end.x)):
		_prism_recovering = true
		prism.respawn()

func _update_prism_filter() -> void:
	if _prism_recovering and prism.global_position.distance_to(prism._home) < 70.0 and prism.modulate.a > 0.95:
		_prism_recovering = false
	var was_transmitting := prism_transmitting
	prism_transmitting = false
	# Physical seating alone is insufficient: the real beam must intersect
	# the upper facet on its way to the final receiver.
	if not _prism_recovering and not prism.freeze and prism.modulate.a > 0.95 and prism.linear_velocity.length() < 35.0 and prism.global_position.distance_to(PRISM_CRADLE) < PRISM_TOLERANCE and active_receiver == 1 and beam.size() >= 2:
		var facet: Vector2 = prism.optical_center()
		var start: Vector2 = beam[beam.size()-2]
		var finish: Vector2 = beam[beam.size()-1]
		var contact := Geometry2D.get_closest_point_to_segment(facet,start,finish)
		if contact.distance_to(facet) <= 23.0:
			prism_transmitting = true
			_filtered_start = contact
	prism.transmitting = prism_transmitting
	if was_transmitting != prism_transmitting:
		queue_redraw()

func _process(delta: float) -> void:
	_visual_time = fmod(_visual_time + delta, TAU * 10.0)
	for i in _mirror_angles.size():
		_mirror_angles[i] = move_toward(_mirror_angles[i], float(orientations[i]) * PI / 4.0, delta * 6.0)
	# Only the small interactive optical layer redraws; architecture is cached separately.
	queue_redraw()

func _trace_beam() -> void:
	var path := PackedVector2Array([SOURCE])
	var start := SOURCE
	var direction := Vector2.RIGHT
	var last_mirror := -1
	active_receiver = -1
	for bounce in 6:
		var finish := start + direction * RAY_LENGTH
		var distance := RAY_LENGTH
		var target := -1
		var receiver := -1
		var query := PhysicsRayQueryParameters2D.create(start, finish, 1)
		var hit := get_world_2d().direct_space_state.intersect_ray(query)
		if not hit.is_empty():
			finish = hit.position
			distance = start.distance_to(finish)
		for i in MIRRORS.size():
			if i == last_mirror:
				continue
			var center: Vector2 = MIRRORS[i]
			var tangent := Vector2(1.0, float(orientations[i])).normalized()
			var point: Variant = Geometry2D.segment_intersects_segment(start, finish, center - tangent * MIRROR_HALF, center + tangent * MIRROR_HALF)
			if point == null:
				continue
			var contact: Vector2 = point
			var gap := start.distance_to(contact)
			if gap > 1.0 and gap < distance:
				distance = gap
				target = i
		for i in RECEIVERS.size():
			var center: Vector2 = RECEIVERS[i]
			var along := (center - start).dot(direction)
			if along > 1.0 and along < distance and (start + direction * along).distance_to(center) <= 22.0:
				distance = along
				receiver = i
				target = -1
		var endpoint := start + direction * distance
		path.append(endpoint)
		if receiver >= 0:
			active_receiver = receiver
			break
		if target < 0:
			break
		var normal := Vector2(1.0, float(orientations[target])).normalized().orthogonal()
		direction = (direction - 2.0 * direction.dot(normal) * normal).normalized()
		start = endpoint + direction * 2.0
		last_mirror = target
	if path != beam:
		beam = path
		queue_redraw()

func _on_exit() -> void:
	if sanctuary_powered and gate.is_open:
		super._on_exit()

func puzzle_hint() -> String:
	if not first_powered:
		return "Cast toward the lower mirror to send moonlight upstairs. The first receiver powers the lift."
	if not sanctuary_powered:
		return "Ride the lift upstairs. Turn the upper mirror toward the left receiver, then carry the nearby prism to its brass cradle. Hold Hand to set it down."
	return "The west gallery exit is open."

func watch_count() -> String:
	return "1/1" if watch.collected else "0/1"

func _draw() -> void:
	if beam.size() >= 2:
		draw_polyline(beam, Color(0.57,0.44,0.94,0.09), 44, true)
		draw_polyline(beam, Color(0.64,0.54,0.96,0.15), 24, true)
		draw_polyline(beam, Color(0.72,0.62,1.0,0.32), 13, true)
		draw_polyline(beam, Color("e9e3ff"), 2.5, true)
		for i in range(1, beam.size() - 1):
			var glow := 5.0 + 1.5 * sin(_visual_time * 4.0 + i)
			draw_circle(beam[i], glow * 3.0, Color(0.69,0.58,1.0,0.11))
			draw_circle(beam[i], glow, Color("f0e9ff"))
	if prism_transmitting and beam.size() >= 2:
		var endpoint: Vector2 = beam[beam.size()-1]
		draw_line(_filtered_start,endpoint,Color(0.96,0.49,0.79,0.17),30,true)
		draw_line(_filtered_start,endpoint,Color("f7c7ed"),4.0,true)
	if _art.size()==6:
		_draw_painted_optics()
		return
	var cradle := PRISM_CRADLE + Vector2(0,20)
	draw_rect(Rect2(cradle-Vector2(54,5),Vector2(108,5)),Color("c4a17b"))
	for side in [-1,1]:
		var edge := cradle + Vector2(float(side)*53.0,-10)
		draw_line(edge,edge+Vector2(0,-16),Color("b99972"),3,true)
		draw_circle(edge+Vector2(0,-17),3.0,Color("e9d0ad"))
	draw_arc(PRISM_CRADLE+Vector2(0,-58),30,0,TAU,36,Color(0.78,0.62,0.91,0.25),1.5,true)
	# Ground-floor moon lantern on a brass pedestal, visibly emitting right.
	var base := SOURCE+Vector2(0,80)
	draw_rect(Rect2(base-Vector2(26,7),Vector2(52,7)),Color("87715a"))
	draw_rect(Rect2(SOURCE+Vector2(-9,20),Vector2(18,53)),Color("514155"))
	draw_line(SOURCE+Vector2(-7,22),base+Vector2(-7,-8),Color("c4aa85"),2,true)
	draw_texture_rect(preload("res://art/effects/moon_glow.tres"),Rect2(SOURCE-Vector2(55,55),Vector2(110,110)),false,Color("cdb7ff",0.58))
	draw_circle(SOURCE,24,Color("382d49"))
	draw_arc(SOURCE,23,0,TAU,48,Color("b79b79"),3,true)
	draw_circle(SOURCE,13,Color("eee9ff"))
	draw_line(SOURCE+Vector2(16,0),SOURCE+Vector2(29,0),Color("fff1ff"),3,true)
	for i in MIRRORS.size():
		var center: Vector2 = MIRRORS[i]
		var tangent := Vector2.from_angle(_mirror_angles[i])
		var normal := tangent.orthogonal()
		var close := center.distance_to(player.global_position + Vector2(0,-66)) < 175.0
		draw_circle(center,43,Color("17121e"))
		draw_arc(center,42,0,TAU,48,Color("a78a66"),4,true)
		draw_arc(center,36,0,TAU,48,Color("51445c"),3,true)
		for j in 8:
			var radial := Vector2.from_angle(float(j) * TAU / 8.0)
			draw_line(center + radial*42.0, center + radial*48.0, Color("bca481"),3,true)
			draw_circle(center + radial*42.0,2.0,Color("e1cb9f"))
		var silver := PackedVector2Array([center-tangent*33.0-normal*8.0,center+tangent*33.0-normal*8.0,center+tangent*33.0+normal*8.0,center-tangent*33.0+normal*8.0])
		draw_colored_polygon(silver,Color("c9cce0"))
		draw_line(center-tangent*31.0-normal*5.0,center+tangent*31.0-normal*5.0,Color("fff0d6"),2,true)
		draw_line(center-tangent*31.0+normal*6.0,center+tangent*31.0+normal*6.0,Color("82769d"),3,true)
		if close:
			draw_arc(center,49,0,TAU,48,Color(0.8,0.69,1.0,0.55),1.5,true)
	for i in RECEIVERS.size():
		var center: Vector2 = RECEIVERS[i]
		var powered := first_powered if i == 0 else sanctuary_powered
		draw_circle(center,34,Color(0.65,0.5,1.0,0.23) if powered else Color("262034"))
		draw_arc(center,24,0,TAU,40,Color("c6aa79"),4,true)
		draw_circle(center,12,Color("efe5ff") if powered else Color("655779"))
		if active_receiver == i:
			draw_arc(center,31.0 + 3.0*sin(_visual_time*4.0),0,TAU,40,Color(0.84,0.74,1.0,0.65),2,true)


func _draw_painted_optics() -> void:
	# Register the emitter lens and receiver centres with the unchanged ray coordinates.
	draw_texture_rect(_art["emitter"],Rect2(SOURCE-Vector2(36,39),Vector2(53,119)),false)
	draw_texture_rect(_art["cradle"],Rect2(PRISM_CRADLE+Vector2(-53,10),Vector2(106,12)),false)
	for i in MIRRORS.size():
		var center: Vector2 = MIRRORS[i]
		draw_texture_rect(_art["mirror_frame"],Rect2(center-Vector2(49,54),Vector2(98,134)),false)
		draw_set_transform(center,_mirror_angles[i])
		draw_texture_rect(_art["mirror_blade"],Rect2(-37,-10,74,20),false)
		draw_set_transform(Vector2.ZERO)
		if center.distance_to(player.global_position+Vector2(0,-66))<175.0:
			OPTICS.glow(self,center,Vector2(112,112),0.25)
	for i in RECEIVERS.size():
		var center: Vector2 = RECEIVERS[i]
		var powered := first_powered if i==0 else sanctuary_powered
		draw_texture_rect(_art["receiver"],Rect2(center-Vector2(35,42),Vector2(70,84)),false,Color.WHITE if powered or active_receiver==i else Color(0.52,0.48,0.67))
		if powered or active_receiver==i:
			OPTICS.glow(self,center,Vector2(95,95),0.48+0.12*sin(_visual_time*4.0))
	OPTICS.glow(self,SOURCE,Vector2(75,75),0.55)
