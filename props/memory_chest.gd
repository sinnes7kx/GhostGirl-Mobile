extends Node2D
## A Memory Chest: drops out of a moonlit shimmer, lands with a thump and waits, closed and faintly
## glowing, until it is opened. Its origin is the middle of its base. It never touches the puzzle:
## no collision, nothing to carry, nothing on the plates.
signal landed
signal opened
const BODY := preload("res://art/memory_chest/body.png")
const LID := preload("res://art/memory_chest/lid.png")
const GLOW := preload("res://art/effects/moon_glow.tres")
const WIDE := 104.0                ## width in the world; she is about a hundred tall
const UNIT := WIDE / 356.0         ## both paintings are 356 across
const DROP_FROM := 230.0
const FALL := 0.42
const OPENING := 0.62
var tint := Color("f3c7e0")
var clock := 0.0
var _landed := false
var _open_at := -1.0
var _shown := false
var _leaving := false

func _ready() -> void:
	z_index = 10
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_cue("throw")

func open(color: Color) -> void:
	if _open_at >= 0.0 or not _landed:
		return
	tint = color
	_open_at = clock
	_cue("gate_ready")

func is_open() -> bool:
	return _shown

func leave() -> void:
	if _leaving:
		return
	_leaving = true
	var fade := create_tween()
	fade.tween_property(self, "modulate:a", 0.0, 0.30)
	fade.tween_callback(queue_free)

## In a room it is heard from where it stands; in the Parlour there is no room to hear it in.
func _cue(kind: String) -> void:
	if get_parent() is Room:
		GameplayFeedback.play_at(self, kind, global_position + Vector2(0, -30))
	else:
		GameplayFeedback.play_over(get_tree(), kind)

func _process(delta: float) -> void:
	clock += delta
	if not _landed and clock >= FALL:
		_landed = true
		_cue("crate")
		landed.emit()
	if _open_at >= 0.0 and not _shown and clock >= _open_at + OPENING:
		_shown = true
		_cue("collect")
		opened.emit()
	queue_redraw()

func _draw() -> void:
	var fall := clampf(clock / FALL, 0.0, 1.0)
	var up := (1.0 - fall * fall) * DROP_FROM
	var since := clock - FALL
	# One small bounce, and the squash of something heavy.
	if since > 0.0 and since < 0.20:
		up = sin(since / 0.20 * PI) * 7.0
	var squash := 0.0 if since < 0.0 else exp(-since * 13.0) * cos(since * 34.0) * 0.10
	var lift := 0.0
	if _open_at >= 0.0:
		var u := clampf((clock - _open_at) / OPENING, 0.0, 1.0)
		if u < 0.35:
			squash += sin(u / 0.35 * PI * 3.0) * 0.022   # it stirs before it gives
		else:
			var v := (u - 0.35) / 0.65 - 1.0
			lift = 1.0 + 2.2 * v * v * v + 1.2 * v * v    # overshoots a little
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var near := clampf(1.0 - up / DROP_FROM, 0.15, 1.0)
	var shade := Vector2(WIDE * 1.25, 17.0) * (0.55 + 0.45 * near)
	draw_texture_rect(GLOW, Rect2(-shade * 0.5 + Vector2(0, -2), shade), false, Color(0.02, 0.0, 0.05, 0.75 * near))
	var breath := 0.5 + 0.5 * sin(clock * 2.3)
	var halo := Vector2(WIDE * 1.9, WIDE * 1.45) * (1.0 + 0.45 * lift)
	draw_texture_rect(GLOW, Rect2(Vector2(0, -40 - up) - halo * 0.5, halo), false, Color(tint, 0.20 + 0.10 * breath + 0.38 * lift))
	draw_set_transform(Vector2(0, -up), 0.0, Vector2(UNIT * (1.0 + squash), UNIT * (1.0 - squash)))
	var mouth := -178.0 + 12.0
	if lift > 0.01:
		# The lining behind, then the light that has been waiting inside.
		var rise := 92.0 * lift
		draw_colored_polygon(PackedVector2Array([Vector2(-152, mouth), Vector2(-146, mouth - rise), Vector2(158, mouth - rise), Vector2(170, mouth)]), Color("1a0f1e"))
		draw_polygon(PackedVector2Array([Vector2(-150, mouth), Vector2(-146, mouth - rise), Vector2(158, mouth - rise), Vector2(168, mouth)]), PackedColorArray([Color(tint, 0.95 * lift), Color(tint, 0.12), Color(tint, 0.12), Color(tint, 0.95 * lift)]))
	draw_texture_rect(BODY, Rect2(-178, -178, 356, 178), false)
	# Hinged at the back: as it opens the lid climbs and foreshortens.
	var tall := 102.0 * (1.0 - 0.42 * lift)
	var foot := mouth + 4.0 - 88.0 * lift
	draw_texture_rect(LID, Rect2(-178, foot - tall, 356, tall), false, Color.WHITE.lerp(Color(0.80, 0.72, 0.84), lift * 0.6))
	if lift > 0.01:
		for i in 7:
			var lean := (float(i) - 3.0) * 0.17 + 0.05 * sin(clock * 1.3 + float(i))
			var way := Vector2(sin(lean), -cos(lean))
			var side := Vector2(way.y, -way.x) * (26.0 + 12.0 * sin(float(i) * 2.1 + clock * 2.0))
			var root := Vector2((float(i) - 3.0) * 40.0, mouth)
			var tip := root + way * 420.0 * lift
			draw_polygon(PackedVector2Array([root - side * 0.4, tip - side, tip + side, root + side * 0.4]), PackedColorArray([Color(tint.lerp(Color.WHITE, 0.4), 0.30 * lift), Color(tint, 0), Color(tint, 0), Color(tint.lerp(Color.WHITE, 0.4), 0.30 * lift)]))
	draw_set_transform(Vector2(0, -up), 0.0, Vector2.ONE)
	for i in 9:
		var u := fposmod(clock * (0.22 + 0.05 * sin(float(i) * 2.7)) + float(i) * 0.618, 1.0)
		var at := Vector2(sin(float(i) * 5.3 + clock * 0.6) * WIDE * 0.46, -44.0 - u * (46.0 + 70.0 * lift))
		var mote := Vector2.ONE * (5.0 + 4.0 * absf(sin(float(i) * 3.1)))
		draw_texture_rect(GLOW, Rect2(at - mote * 0.5, mote), false, Color(1.0, 0.88, 0.74, sin(u * PI) * 0.85))
	draw_set_transform(Vector2.ZERO)
