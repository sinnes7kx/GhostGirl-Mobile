extends Node2D
## The chain itself, wheels, bell, claw and gate. Pictures and light only; all lengths come from the room.
const LIGHT := preload("res://effects/interaction_light.gd")
const PROP_PAINT := preload("res://art/biome_prop_paint.gd")
const LEDGE := preload("res://art/clockwork_nave/moon_gallery.png")
const LINKS := preload("res://art/weighed_door/chain.png")
const SHEAVE := preload("res://art/long_chain/sheave.png")
const SHEAVE_SHAPE := preload("res://art/long_chain/sheave_shape.png")
const CLAW := preload("res://art/long_chain/claw.png")
const CLAW_SHAPE := preload("res://art/long_chain/claw_shape.png")
const SKIN := preload("res://art/long_chain/bell_skin.png")
const RELIEF := preload("res://effects/forged_relief.gdshader")
const ROUND := preload("res://effects/round_bell.gdshader")
const MOTION := preload("res://effects/cosmetic_motion.gd")
const ART := "res://art/weighed_door/"
const BEAM := -62.0                ## the axles of the four wheels
const RADIUS := 39.0
const APART := 11.0                ## the two strands the ring hangs in
const BELL_SCALE := 0.62
const THICK := 12.0
var gate: Gate
var bars: Sprite2D
var _room: Node2D
var _clock := 0.0
var _wheels: Array[Sprite2D] = []
var _claw: Sprite2D
var _bell: Array[Sprite2D] = []       ## the hollow behind the ring, the metal before it
var _sway := Vector2.ZERO             ## the bell's angle and its speed
var _twist := Vector2.ZERO            ## which side it shows, and that speed
var _ring_was := 1.0

func _ready() -> void:
	_room = get_parent()
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	gate = _room.get_node("Gate") as Gate
	gate.self_modulate.a = 0.0
	bars = _sprite(gate, ART + "gate_bars.png", Vector2(-56, -gate.height), 112.0)
	PROP_PAINT.apply_sprite(bars, "gate", gate.prop_biome, gate.height)
	bars.region_enabled = true
	bars.region_rect = Rect2(Vector2.ZERO, bars.texture.get_size())
	_sprite(gate, ART + "gate_header.png", Vector2(-64, -gate.height - 5), 128.0)
	var x_ring: float = _room.get_node("Ring").position.x
	for x: float in [_room.get_node("Pan").position.x + RADIUS, x_ring - APART - RADIUS, x_ring + APART + RADIUS, gate.position.x - RADIUS]:
		_wheels.append(_solid(SHEAVE, SHEAVE_SHAPE, Vector2(x, BEAM), 82.0, 0.17))
	_claw = _solid(CLAW, CLAW_SHAPE, _room.get_node("Claw").position + Vector2(0, 16.5), 95.0, 0.13)
	# The metal of the bell hangs in front of the ring, its dark hollow behind.
	for hollow: bool in [true, false]:
		var half := Sprite2D.new()
		half.texture = SKIN
		half.centered = false
		half.scale = Vector2(180, 166) * BELL_SCALE / SKIN.get_size()
		half.offset = Vector2(-0.5 * SKIN.get_width(), -6.0 / 166.0 * SKIN.get_height())
		half.position = Vector2(x_ring, -2.0)
		half.show_behind_parent = hollow       # chain and ring pass between the two
		half.z_index = 0 if hollow else 3
		var turned := ShaderMaterial.new()
		turned.shader = ROUND
		turned.set_shader_parameter("hollow_part", hollow)
		half.material = turned
		add_child(half)
		_bell.append(half)

## A forged thing with a true thickness; `extent` is its longer side in the room.
func _solid(paint: Texture2D, shape: Texture2D, at: Vector2, extent: float, thick: float) -> Sprite2D:
	const MARGIN := 1.25
	var s := Sprite2D.new()
	var size := paint.get_size()
	var longest := maxf(size.x, size.y)
	s.texture = paint
	s.position = at
	s.scale = Vector2.ONE * extent / longest * MARGIN
	var made := ShaderMaterial.new()
	made.shader = RELIEF
	made.set_shader_parameter("shape", shape)
	made.set_shader_parameter("aspect", size / longest)
	made.set_shader_parameter("thick", thick)
	made.set_shader_parameter("room", MARGIN)
	s.material = made
	add_child(s)
	return s

## What stands to the side of the view is seen from the side.
func _seen_from(at: Vector2) -> Vector2:
	var camera := get_viewport().get_camera_2d()
	var eye := camera.get_screen_center_position() if camera != null else Vector2(800, 200)
	return Vector2(clampf((eye.x - at.x) / 900.0, -0.62, 0.62), clampf((eye.y - at.y) / 1500.0, -0.25, 0.32))

func _turn_things(delta: float) -> void:
	var paid: Dictionary = _room.get("paid")
	var pan_run: float = paid["pan"] + float(_room.get("bight"))
	var up: float = paid["gate"]
	for i in _wheels.size():
		var made := _wheels[i].material as ShaderMaterial
		made.set_shader_parameter("angle", (-pan_run if i < 2 else up) / RADIUS)
		made.set_shader_parameter("view", _seen_from(_wheels[i].position))
	(_claw.material as ShaderMaterial).set_shader_parameter("view", _seen_from(_claw.position))
	# The ring going home knocks the bell; the running chain stirs it a little.
	var ring: float = paid["ring"]
	if ring <= 0.0 and _ring_was > 0.0:
		_sway.y += 1.5
		_twist.y += 2.4
	elif absf(ring - _ring_was) > 0.5:
		_twist.y += (ring - _ring_was) * 0.012
	_ring_was = ring
	_sway = MOTION.spring(_sway, 0.006 * sin(_clock * 0.9), delta, 26.0, 0.9)
	_twist = MOTION.spring(_twist, 0.05 * sin(_clock * 0.37), delta, 3.0, 0.6)
	var seen := _seen_from(_bell[0].position)
	for half in _bell:
		half.rotation = _sway.x
		var turned := half.material as ShaderMaterial
		turned.set_shader_parameter("twist", _twist.x + seen.x)
		turned.set_shader_parameter("below", clampf(0.20 + seen.y * 0.45, 0.10, 0.36))

func _sprite(parent: Node2D, path: String, at: Vector2, breadth: float) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load(path) as Texture2D
	s.centered = false
	s.position = at
	s.scale = Vector2.ONE * breadth / s.texture.get_width()
	parent.add_child(s)
	return s

func _process(delta: float) -> void:
	_clock += delta
	var tex_size := bars.texture.get_size()
	var cut := minf(clampf(float(_room.call("gate_raised")) / gate.height, 0.0, 1.0) * tex_size.y, tex_size.y - 1.0)
	bars.region_rect = Rect2(0, cut, tex_size.x, tex_size.y - cut)
	bars.visible = cut < tex_size.y - 3.0
	_turn_things(delta)
	queue_redraw()

## A run of chain from a to b; `run` is how far it has slipped along that way.
func _chain(a: Vector2, b: Vector2, run: float) -> void:
	var along := b - a
	if along.length() < 1.0:
		return
	var k := LINKS.get_width() / THICK
	draw_set_transform(a, along.angle() - PI * 0.5)
	draw_texture_rect_region(LINKS, Rect2(-THICK * 0.5, 0, THICK, along.length()), Rect2(0, fposmod(-run * k, LINKS.get_height()), LINKS.get_width(), along.length() * k), Color(0.88, 0.84, 0.94))
	draw_set_transform(Vector2.ZERO)

func _draw() -> void:
	var paid: Dictionary = _room.get("paid")
	var pan: Node2D = _room.get_node("Pan")
	var ring: Node2D = _room.get_node("Ring")
	var link: Node2D = _room.get_node("ChainLink")
	var claw: Vector2 = _room.get_node("Claw").position
	var bight: float = _room.get("bight")
	var down: float = paid["pan"]
	var up: float = paid["gate"]
	var pan_run := down + bight
	var x_pan := pan.position.x
	var x_ring := ring.position.x
	var x_gate := gate.position.x
	# Claw and everything of the pan's own end.
	LIGHT.halo(self, claw, Vector2(90, 90), Color("d9b8ff"), 0.16 + 0.10 * sin(_clock * 1.7))
	var yoke := pan.position + Vector2(0, -122)
	for side: float in [-1.0, 1.0]:
		_chain(yoke, pan.position + Vector2(side * 68, 2), 0.0)
	_chain(link.position, yoke, 0.0)
	_chain(Vector2(x_pan, BEAM), link.position, pan_run)
	# Along the beam, over the wheels, through the bell and down to the gate.
	var top := BEAM - RADIUS
	_chain(Vector2(x_pan + RADIUS, top), Vector2(x_ring - APART - RADIUS, top), -pan_run)
	_chain(Vector2(x_ring - APART, BEAM), Vector2(x_ring - APART, ring.position.y - 24), -pan_run)
	_chain(Vector2(x_ring + APART, BEAM), Vector2(x_ring + APART, ring.position.y - 24), up)
	_chain(Vector2(x_ring + APART + RADIUS, top), Vector2(x_gate - RADIUS, top), up)
	_chain(Vector2(x_gate, BEAM), gate.position + Vector2(0, -gate.height), up)
	if ring.position.y > 100.0:
		for side: float in [-1.0, 1.0]:              # seen again below the mouth
			_chain(Vector2(x_ring + side * APART, 62), Vector2(x_ring + side * 5.0, ring.position.y - 21), up if side > 0 else -pan_run)
	for ledge in _room.get_node("Ledges").get_children():
		var shape := ledge.get_node("CollisionShape2D") as CollisionShape2D
		var wide := (shape.shape as RectangleShape2D).size.x
		var x := 0.0
		while x < wide - 0.5:                        # always the same size of stone
			var part := minf(92.0, wide - x)
			draw_texture_rect_region(LEDGE, Rect2(ledge.position + Vector2(x - wide * 0.5, -4), Vector2(part, 31)), Rect2(0, 18, part / 0.46, 31.0 / 0.46), Color(0.92, 0.88, 1.0))
			x += part
