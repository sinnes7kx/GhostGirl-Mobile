extends Room
## First playable reflection chamber. Original geometry, provisional architectural art.
## Mirrors are rotated by the real moon spell. The beam reflects geometrically and is
## stopped by solid bodies; neither receiver is activated by a proximity shortcut.
const SOURCE := Vector2(1400, 420)
const MIRRORS := [Vector2(3150,420), Vector2(3150,1120), Vector2(900,1120), Vector2(900,1820)]
const RECEIVERS := [Vector2(3800,1120), Vector2(2700,1820)]
const CAST_RANGE := 145.0
const MIRROR_HALF := 31.0
const RAY_LENGTH := 6500.0
var orientations: Array[int] = [-1, 1, 1, -1]
var beam := PackedVector2Array()
var first_powered := false
var sanctuary_powered := false
var active_receiver := -1
@onready var player: Player = $Player
@onready var gate: Gate = $Gate
@onready var gallery_gate: Gate = $GalleryGate
@onready var watch: Node2D = $HiddenWatch

func _ready() -> void:
	super._ready()
	player.moon_spell_cast.connect(_on_spell)
	for lift: MoonLift in [$EntryLift, $MiddleLift, $CrownLift]:
		lift.powered = true

func _on_spell(origin: Vector2, direction: int) -> void:
	if is_solved:
		return
	var nearest := -1
	var best := CAST_RANGE
	for i in MIRRORS.size():
		var offset: Vector2 = MIRRORS[i] - origin
		if absf(offset.y) <= 65.0 and offset.x * direction >= -12.0 and offset.length() <= best:
			nearest = i
			best = offset.length()
	if nearest >= 0:
		orientations[nearest] *= -1
		queue_redraw()

func _physics_process(_delta: float) -> void:
	_trace_beam()
	if active_receiver == 0 and not first_powered:
		first_powered = true
		gallery_gate.set_open(true)
	if active_receiver == 1 and first_powered and not sanctuary_powered:
		sanctuary_powered = true
		gate.set_open(true)
	watch.update_reveal(player, sanctuary_powered and watch.global_position.distance_to(player.global_position + Vector2(0,-40)) < 165.0)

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
		return "Follow the moonlight from the crown gallery to the first brass receiver. Cast at a nearby mirror to turn it."
	if not sanctuary_powered:
		return "The first receiver is charged. Redirect the beam through the western mirrors to the lower receiver."
	return "The sanctuary below is open."

func watch_count() -> String:
	return "1/1" if watch.collected else "0/1"

func _draw() -> void:
	# Provisional geometry-matched architecture; never stretch an old room painting.
	for i in 30:
		var t := float(i) / 29.0
		draw_rect(Rect2(0, t * 3000.0, 4200, 105), Color("302940").lerp(Color("110d18"), t))
	for floor_y in [500.0,1200.0,1900.0,2600.0]:
		for x in range(120, 4200, 420):
			var top := Vector2(float(x), floor_y - 590.0)
			var left := top + Vector2(-175, 210)
			var right := top + Vector2(175, 210)
			var arch := PackedVector2Array([left, top+Vector2(-150,112), top+Vector2(-90,38), top, top+Vector2(90,38), top+Vector2(150,112), right])
			draw_polyline(arch, Color("71627f"), 9, true)
			draw_line(left, Vector2(left.x,floor_y), Color("4c405a"), 12, true)
			draw_line(right, Vector2(right.x,floor_y), Color("4c405a"), 12, true)
			draw_line(top, Vector2(top.x,floor_y-18), Color("4c405a"), 2, true)
	for rail in [Vector3(400,1900,2600),Vector3(2100,1200,1900),Vector3(400,500,1200)]:
		for x in [rail.x-77.0,rail.x+77.0]:
			draw_line(Vector2(x,rail.y),Vector2(x,rail.z),Color("8b735e"),4,true)
	if beam.size() >= 2:
		draw_polyline(beam, Color(0.57,0.44,0.94,0.13), 34, true)
		draw_polyline(beam, Color(0.72,0.62,1.0,0.32), 13, true)
		draw_polyline(beam, Color("e9e3ff"), 3, true)
	draw_circle(SOURCE,30,Color(0.74,0.65,1.0,0.20))
	draw_circle(SOURCE,13,Color("eee9ff"))
	for i in MIRRORS.size():
		var center: Vector2 = MIRRORS[i]
		var tangent := Vector2(1.0,float(orientations[i])).normalized()
		draw_circle(center,40,Color("282132"))
		draw_arc(center,39,0,TAU,40,Color("b8a077"),3,true)
		draw_line(center-tangent*MIRROR_HALF,center+tangent*MIRROR_HALF,Color("d9c4a0"),11,true)
		draw_line(center-tangent*MIRROR_HALF,center+tangent*MIRROR_HALF,Color("dbe6f8"),6,true)
	for i in RECEIVERS.size():
		var center: Vector2 = RECEIVERS[i]
		var powered := first_powered if i == 0 else sanctuary_powered
		draw_circle(center,34,Color(0.65,0.5,1.0,0.23) if powered else Color("262034"))
		draw_arc(center,24,0,TAU,40,Color("c6aa79"),4,true)
		draw_circle(center,12,Color("efe5ff") if powered else Color("655779"))
