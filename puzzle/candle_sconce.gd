class_name CandleSconce
extends Node2D
## Altar candles that burn for as long as a steady lantern stands near enough.
## Position is the middle flame.
const STAND := preload("res://art/lantern_bride/sconce.png")
const FLAME := preload("res://art/lantern_bride/flame.png")
const GLOW := preload("res://art/clockwork_nave/lantern_glow.png")
## World size of a texture pixel; the altar was painted a third too narrow, and this undoes it.
const PX := Vector2(0.30, 0.2222)
const WICKS := [Vector2.ZERO, Vector2(-24.6, 35.7), Vector2(24.0, 35.7)]
## Moments of steady light before the wicks take.
@export_range(0.0, 1.0, 0.05) var catch_seconds := 0.3
var lit := false
var energy := 0.0
var _warm := 0.0
var _clock := 0.0

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_clock = position.x * 0.01

func is_powered() -> bool:
	return lit

func _physics_process(delta: float) -> void:
	var light := LanternLight.on(self, global_position)
	# Burning wicks do not mind the lantern being set down; only its leaving.
	_warm = _warm + delta if light != null and (lit or light.steady()) else 0.0
	var now := light != null and _warm >= catch_seconds
	if now == lit:
		return
	lit = now
	GameplayFeedback.play_at(self, "spell_hit" if lit else "spell_miss", global_position, 0.6, false)

func _process(delta: float) -> void:
	_clock += delta
	energy = move_toward(energy, 1.0 if lit else 0.0, delta * 3.2)
	queue_redraw()

func _draw() -> void:
	var tone := Color(0.56, 0.52, 0.72).lerp(Color(1.08, 1.02, 0.98), energy)
	draw_texture_rect(STAND, Rect2(Vector2(-52.8, 2.0), Vector2(STAND.get_size()) * PX), false, tone)
	if energy <= 0.0:
		return
	var glow := 150.0 + 6.0 * sin(_clock * 3.7)
	draw_texture_rect(GLOW, Rect2(-glow, -glow + 14.0, glow * 2.0, glow * 2.0), false, Color(1.0, 0.86, 0.72, 0.34 * energy))
	for i in WICKS.size():
		var stir := sin(_clock * (7.0 + float(i)) + float(i) * 2.1)
		var extent := Vector2(FLAME.get_size()) * PX * Vector2(1.25 - 0.05 * stir, 1.25 + 0.09 * stir) * energy
		var foot: Vector2 = WICKS[i] + Vector2(stir * 0.4, 9.0)
		draw_texture_rect(FLAME, Rect2(foot - Vector2(extent.x * 0.5, extent.y * 0.85), extent), false, Color(1.25, 1.15, 1.05, energy))
