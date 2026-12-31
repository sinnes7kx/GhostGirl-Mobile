class_name LanternOrder
extends Node2D
## Lanterns that must be lit in the right order, and the frieze that shows it: one
## frame for each, from left to right, with its emblem and one flame more every time.
## A lantern lit out of turn puts them all out. Position is the middle of the frieze.
signal completed
signal failed
const PAINT := preload("res://kit/moon_paint.gd")
const OPTICS := preload("res://art/reflections/optics_source.gd")
const FRAME := 92.0
const GAP := 118.0
## In the order they must be lit.
@export var lanterns: Array[NodePath] = []
var progress := 0
var is_complete := false
var _doubt := 0.0            ## left of the moment before the lights go out
var _shown := PackedFloat32Array()
var _clock := 0.0

func _ready() -> void:
	z_index = -1
	PAINT.soften(self)
	_shown.resize(lanterns.size())
	for i in lanterns.size():
		var lantern := lantern_at(i)
		if lantern != null:
			lantern.struck.connect(_on_struck.bind(i))

func lantern_at(index: int) -> MoonLantern:
	return get_node_or_null(lanterns[index]) as MoonLantern

func is_powered() -> bool:
	return is_complete

func _on_struck(index: int) -> void:
	var lantern := lantern_at(index)
	if _doubt > 0.0 or index != progress:
		_doubt = maxf(_doubt, 0.45)
		return
	progress += 1
	GameplayFeedback.play_at(self, "support", lantern.global_position, 1.0, false)
	if progress < lanterns.size():
		return
	is_complete = true
	for i in lanterns.size():
		lantern_at(i).settled = true
	GameplayFeedback.play_at(self, "toll", lantern.global_position, 1.0, false)
	completed.emit()

func _physics_process(delta: float) -> void:
	if _doubt <= 0.0:
		return
	_doubt -= delta
	if _doubt > 0.0:
		return
	progress = 0
	for i in lanterns.size():
		var lantern := lantern_at(i)
		if lantern != null:
			if lantern.lit:
				GameplayFeedback.play_at(self, "spell_miss", lantern.global_position, 1.0, false)
			lantern.put_out()
	failed.emit()

func _process(delta: float) -> void:
	_clock += delta
	for i in _shown.size():
		_shown[i] = move_toward(_shown[i], 1.0 if i < progress else 0.0, delta * 3.0)
	queue_redraw()

func _draw() -> void:
	var emblems: Array[Texture2D] = []
	for i in lanterns.size():
		var lantern := lantern_at(i)
		emblems.append(lantern.emblem if lantern != null else null)
	frieze(self, emblems, _shown, _clock)

static func frieze(item: CanvasItem, emblems: Array[Texture2D], shown: PackedFloat32Array, clock: float) -> void:
	for i in emblems.size():
		var at := Vector2((float(i) - (emblems.size() - 1) * 0.5) * GAP, 0)
		var light := shown[i] if i < shown.size() else 0.0
		PAINT.glow(item, at, Vector2(150, 150), Color(1.0, 0.82, 0.70, 0.14 + 0.5 * light))
		PAINT.fitted(item, OPTICS.texture("mirror_frame"), at, FRAME)
		PAINT.fitted(item, emblems[i], at + Vector2(0, -5), 40.0, Color(0.92, 0.88, 1.0).lerp(Color(1.25, 1.15, 1.0), light))
		for k in i + 1:
			var foot := at + Vector2((float(k) - i * 0.5) * 20.0, 80)
			var stir := sin(clock * 7.3 + k * 2.1 + i)
			var extent := Vector2(17.0 - stir * 0.6, 24.0 + stir * 1.6)
			item.draw_texture_rect(PAINT.soft(PAINT.FLAME), Rect2(foot - Vector2(extent.x * 0.5, extent.y), extent), false, Color(1.25, 1.15, 1.05, 0.75 + 0.25 * light))
