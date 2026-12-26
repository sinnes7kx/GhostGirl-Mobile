extends Node2D
## Pictures and light for Second Hand; nothing here touches a body or a rule.
const LIGHT := preload("res://effects/interaction_light.gd")
const DIAL := preload("res://art/clockwork_nave/midnight_dial.png")
const WIRE := [Vector2(600, 226), Vector2(690, 250), Vector2(768, 330), Vector2(965, 510)]
@export var door_dial := Vector2(1525, 196)
var gate: Gate
var gear: Crate
var hand: ClockHand
var bars: Sprite2D
var cog: Sprite2D
var doorway: Sprite2D
var _room: Node2D
var _ghost_cog: Sprite2D
var _cog_angle := 0.0
var _clock := 0.0
var _seated := 0.0
var _hour_there := 0.0
var _minute_there := 0.0
var _struck := -1.0

func _ready() -> void:
	_room = get_parent() as Node2D
	gate = _room.get_node("Gate") as Gate
	gear = _room.get_node("Crate") as Crate
	hand = _room.get_node("ClockHand") as ClockHand
	gate.self_modulate.a = 0.0
	gear.self_modulate.a = 0.0
	doorway = $Doorway
	doorway.modulate.a = 0.0
	cog = gear.get_node("PaintedCog")
	_ghost_cog = _room.get_node("Socket/SocketCog")
	bars = gate.get_node("PaintedBars")
	bars.region_enabled = true
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_process(0.0)

func _process(delta: float) -> void:
	_clock += delta
	var tex_size := bars.texture.get_size()
	var progress := clampf(gate._lift / maxf(gate.height - 20.0, 1.0), 0.0, 1.0)
	var cut := minf(progress * tex_size.y, tex_size.y - 1.0)
	bars.region_rect = Rect2(0, cut, tex_size.x, tex_size.y - cut)
	bars.visible = progress < 0.999
	doorway.modulate.a = progress
	var seated := bool(_room.get("cargo_seated"))
	_seated = LIGHT.approach(_seated, 1.0 if seated else 0.0, delta, 0.5)
	_hour_there = LIGHT.approach(_hour_there, 1.0 if hand.at_hour() == 0 and not hand.hour_turning else 0.0, delta, 0.5)
	_minute_there = LIGHT.approach(_minute_there, 1.0 if hand.at_minute() == 0 and not hand.turning else 0.0, delta, 0.5)
	if bool(_room.get("mechanism_latched")):
		_struck = maxf(_struck, 0.0) + delta
	# An empty axle, and the shape of what is missing from it.
	_ghost_cog.visible = not seated
	_ghost_cog.modulate = Color(0.86, 0.78, 1.15, 0.50 + 0.16 * sin(_clock * 2.5))
	cog.modulate = Color(1.25, 1.12, 1.3) if gear.highlighted else Color.WHITE
	# In the air it spins; in its place it turns with the clock.
	if seated:
		_cog_angle = -hand.minute_quarters() * PI
	elif not gear.freeze and gear.linear_velocity.length() > 75.0:
		_cog_angle += delta * clampf(gear.linear_velocity.x / 100.0, -9.0, 9.0)
	cog.rotation = _cog_angle
	queue_redraw()

func _draw() -> void:
	LIGHT.halo(self, WIRE[0], Vector2(120, 120), Color("a99bf0").lerp(Color("ffc58f"), _seated), 0.30 + 0.10 * sin(_clock * 2.5))
	_draw_wire()
	_draw_midnight()
	_draw_door_dial()

## From the gallery into the clock: light runs along it while the cog lies there.
func _draw_wire() -> void:
	var total := 0.0
	for i in WIRE.size() - 1:
		total += (WIRE[i] as Vector2).distance_to(WIRE[i + 1])
	for i in 16:
		var u := fposmod(float(i) / 16.0 + _clock * (0.10 if not hand.turning else 0.30) * _seated, 1.0)
		var left := u * total
		var at: Vector2 = WIRE[-1]
		for k in WIRE.size() - 1:
			var piece := (WIRE[k] as Vector2).distance_to(WIRE[k + 1])
			if left <= piece:
				at = (WIRE[k] as Vector2).lerp(WIRE[k + 1], left / piece)
				break
			left -= piece
		LIGHT.halo(self, at, Vector2.ONE * lerpf(12.0, 20.0, _seated), Color("9a8fd6").lerp(Color("ffc58f"), _seated), (0.34 + 0.42 * _seated) * sin(u * PI))

## Each hand lends the twelve half its light.
func _draw_midnight() -> void:
	var at := Vector2(965, 358)
	var there := 0.36 * _hour_there + 0.30 * _minute_there
	var flash := 0.0
	if _struck >= 0.0:
		there = 0.62
		for toll in 3:
			var since := _struck - 1.15 * float(toll)
			if since > 0.0 and since < 1.5:
				flash = maxf(flash, 1.0 - since / 1.5)
				draw_arc(hand.pivot, 60.0 + 330.0 * sqrt(since / 1.5), 0.0, TAU, 96, Color(1.0, 0.86, 0.72, 0.34 * (1.0 - since / 1.5)), 2.0, true)
	LIGHT.halo(self, at, Vector2(150, 120) * (1.0 + flash * 0.9), Color("ffd0a0"), there + flash * 0.4)

## Over the door hangs a small dial that has always said the same thing.
func _draw_door_dial() -> void:
	var lit := 1.0 if _struck >= 0.0 else 0.0
	LIGHT.halo(self, door_dial, Vector2(130, 130), Color("ffcf9c"), 0.30 + 0.10 * sin(_clock * 1.7) + 0.35 * lit)
	draw_texture_rect(DIAL, Rect2(door_dial - Vector2(31, 31), Vector2(62, 62)), false)
	draw_arc(door_dial, 31.0, 0.0, TAU, 64, Color("4a2f3a"), 4.0, true)
	draw_arc(door_dial, 31.5, 0.0, TAU, 64, Color("c79a7c"), 1.6, true)
	for picture: Texture2D in [ClockHand.SHORT, ClockHand.LONG]:
		draw_set_transform(door_dial, -PI * 0.5, Vector2.ONE * (0.088 if picture == ClockHand.LONG else 0.086))
		draw_texture(picture, Vector2(-ClockHand.AXLE, -picture.get_height() * 0.5), Color(0.55, 0.36, 0.40).lerp(Color(1.3, 1.1, 0.9), lit))
	draw_set_transform(Vector2.ZERO)
