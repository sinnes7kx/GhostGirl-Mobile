extends Control
## A secret found shows itself without stopping play: it leaps up from under the edge of the
## screen, overshoots, turns there in a halo of flickering rays, and drops out again.
const GLOW := preload("res://art/effects/moon_glow.tres")
const RISE := 0.62               ## most of the way in the first tenth of a second, then it settles
const STAY := 3.5
const DROP := 0.17
var prize: Texture2D = preload("res://art/trophies/stopwatch_gold.png")
var tint := Color("ffd9a0")
var large := 1.0
var clock := 0.0

func _ready() -> void:
	name = "SecretWatchToast"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_PAUSABLE

func _process(delta: float) -> void:
	clock += delta
	if clock >= RISE + STAY + DROP:
		queue_free()
	queue_redraw()

## 0 while hidden under the edge, 1 where it rests, more while it overshoots.
func height() -> float:
	if clock > RISE + STAY:
		var fall := clampf((clock - RISE - STAY) / DROP, 0.0, 1.0)
		return 1.0 + 0.10 * sin(minf(fall * 3.0, 1.0) * PI) - fall * fall * 1.1
	return 1.0 - exp(-clock * 11.0) * cos(clock * 17.0)

func _draw() -> void:
	var tall := clampf(size.y * 0.135, 70.0, 150.0) * large
	var rest := size.y - tall * 0.85
	var up := height()
	var at := Vector2(size.x * 0.5, lerpf(size.y + tall, rest, up) + sin(clock * 2.4) * 3.0)
	var arrive := clampf(1.0 - clock / 0.35, 0.0, 1.0)
	var halo := Vector2.ONE * tall * (2.3 + 1.4 * arrive)
	draw_texture_rect(GLOW, Rect2(at - halo * 0.5, halo), false, Color(tint, 0.75))
	draw_texture_rect(GLOW, Rect2(at - halo * 0.28, halo * 0.56), false, Color(1.0, 0.96, 0.90, 0.85))
	for i in 22:
		# Each ray lives its own short life, so the halo never stops glittering.
		var beat := clock * (1.6 + 0.9 * absf(sin(float(i) * 5.1))) + float(i) * 0.37
		var life := sin(fposmod(beat, 1.0) * PI)
		var angle := float(i) * TAU / 22.0 + floorf(beat) * 0.83 + clock * 0.12
		var reach := tall * (0.62 + 0.42 * absf(sin(floorf(beat) * 2.3 + float(i)))) * (0.55 + 0.45 * life) * (1.0 + arrive)
		var side := Vector2.from_angle(angle + PI * 0.5) * tall * 0.020
		draw_polygon(PackedVector2Array([at - side, at + Vector2.from_angle(angle) * reach, at + side]), PackedColorArray([Color(1, 0.97, 0.90, 0.75 * life), Color(tint, 0.0), Color(1, 0.97, 0.90, 0.75 * life)]))
	for i in 12:
		var u := clock * 1.5 - float(i) * 0.03
		if u > 0.0 and u < 1.0:
			var spread := Vector2(sin(float(i) * 4.7) * tall * 2.1 * u, -tall * (0.5 + 1.8 * absf(sin(float(i) * 2.9))) * u + tall * 1.7 * u * u)
			var mote := Vector2.ONE * (16.0 - 9.0 * u)
			draw_texture_rect(GLOW, Rect2(at + spread - mote * 0.5, mote), false, Color(tint.lerp(Color("ffb0d0"), 0.5), 1.0 - u))
	# Turning about its upright axis: narrower, darker at the edge, with its rim showing.
	var turn := clock * 2.6 + arrive * 5.0
	var face := cos(turn)
	var dims := prize.get_size()
	var extent := Vector2(tall * dims.x / dims.y, tall)
	var rim := extent.x * 0.055 * sin(turn)
	for k in 5:
		draw_set_transform(at + Vector2(rim * (1.0 - float(k) * 0.25), 0.0), 0.0, Vector2(maxf(0.05, absf(face)) * signf(face if face != 0.0 else 1.0), 1.0))
		draw_texture_rect(prize, Rect2(-extent * 0.5, extent), false, Color(0.42, 0.28, 0.22) if k < 4 else Color.WHITE.lerp(Color(0.80, 0.70, 0.72), 1.0 - absf(face)))
	draw_set_transform(Vector2.ZERO)
