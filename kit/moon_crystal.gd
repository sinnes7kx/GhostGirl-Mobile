class_name MoonCrystal
extends StaticBody2D
## A growth of amethyst with something frozen inside. Nobody walks through it,
## the hook does not reach into it, and her spell shatters it. What was inside
## is then an ordinary object: it falls, can be carried and presses plates.
## Position is the middle of its root: on the floor, or on the ceiling if `hanging`.
##
## Nothing can be lost: whatever falls into a pit comes back to where it was frozen,
## and a spell on the glowing root calls it back from anywhere else.
signal broken
signal recalled
const PAINT := preload("res://kit/crystal_paint.gd")
const ORB := preload("res://player/moon_orb_effect.gd")
const SHATTER := preload("res://audio/crystal_shatter.wav")
const LAYER := 8          ## like bars: stops her, crates and the hook, lets moonlight in
const FLIGHT := 1.15      ## seconds until the last shard is gone
@export var size := Vector2(128, 128)
@export var hanging := false
## What is frozen inside; empty makes it a plain barrier.
@export var contents: PackedScene
## A spell on the root calls back what was inside.
@export var recallable := true
@export_range(-40.0, 0.0, 0.5) var sound_db := -12.0
var is_broken := false
var held: Node2D
var _groups: Array[StringName] = []
var _shards: Array[Dictionary] = []
var _layers: Array[Node2D] = []   ## light and shards behind what it holds, then in front
var _shape: CollisionShape2D
var _clock := 0.0
var _age := 0.0
var _flash := 0.0

func _ready() -> void:
	add_to_group("moon_orb_target")
	PAINT.OPTICS.soften(self)
	collision_layer = LAYER
	collision_mask = 0
	_shape = get_node_or_null("CollisionShape2D") as CollisionShape2D
	if _shape == null:
		_shape = CollisionShape2D.new()
		_shape.name = "CollisionShape2D"
		add_child(_shape)
	var rect := RectangleShape2D.new()
	rect.size = Vector2(size.x * 0.84, size.y)
	_shape.shape = rect
	_shape.position = middle()
	_shards = PAINT.shards(size, hanging)
	for i in 4:
		var layer := Node2D.new()
		layer.name = ["BackLight", "BackShards", "FrontLight", "FrontShards"][i]
		layer.draw.connect((_draw_light if i % 2 == 0 else _draw_shards).bind(layer, i >= 2))
		_layers.append(layer)
		add_child(layer)
		if i == 1:
			_freeze_contents()

func middle() -> Vector2:
	return Vector2(0, size.y * (0.5 if hanging else -0.5))

func is_powered() -> bool:
	return is_broken

## Inside, it is only a picture: no body, no weight, nothing to hook or pick up.
func _freeze_contents() -> void:
	if contents == null:
		return
	held = contents.instantiate() as Node2D
	if held == null:
		return
	held.position = Vector2(0, size.y * (0.46 if hanging else -0.40))
	held.process_mode = Node.PROCESS_MODE_DISABLED
	add_child(held)
	for group in held.get_groups():
		if not String(group).begins_with("_"):
			_groups.append(group)
			held.remove_from_group(group)
	var shadow := held.get_node_or_null("GroundShadow") as CanvasItem
	if shadow != null:
		shadow.hide()

func can_receive_moonlight() -> bool:
	return not is_broken or _can_recall()

## It was carried off, and is neither in her hands nor on its way back.
func _can_recall() -> bool:
	if not recallable or _age < FLIGHT or not is_instance_valid(held) or not held.has_method("respawn"):
		return false
	var player := get_parent().get_node_or_null("Player") as Player
	if player != null and player.carried == held:
		return false
	return absf(held.global_position.x - global_position.x) > 40.0

## The nearest part of the crystal, so that a tall or wide one can be hit anywhere.
func moonlight_target_position() -> Vector2:
	var root := Vector2(0, 14.0 if hanging else -14.0)
	if is_broken:
		return to_global(root)
	var inner := Rect2(middle() - size * 0.5, size).grow_individual(-size.x * 0.25, -14.0, -size.x * 0.25, -14.0)
	var from := _moonlight_source()
	if from == Vector2.INF:
		return to_global(middle())
	var at := to_local(from)
	return to_global(Vector2(clampf(at.x, inner.position.x, inner.end.x), clampf(at.y, inner.position.y, inner.end.y)))

func _moonlight_source() -> Vector2:
	var best := Vector2.INF
	for sibling in get_parent().get_children():
		if sibling.get_script() == ORB and not sibling._impact:
			if best == Vector2.INF or sibling.global_position.distance_to(global_position) < best.distance_to(global_position):
				best = sibling.global_position
	if best == Vector2.INF:
		var player := get_parent().get_node_or_null("Player") as Player
		if player != null:
			best = player.global_position + Vector2(0, -66)
	return best

func receive_moonlight() -> bool:
	if not can_receive_moonlight():
		return false
	if is_broken:
		_flash = 1.0
		held.call("respawn")
		recalled.emit()
	else:
		_shatter(to_local(moonlight_target_position()))
	return true

func _shatter(struck: Vector2) -> void:
	is_broken = true
	_flash = 1.0
	collision_layer = 0
	_shape.set_deferred("disabled", true)
	for i in _shards.size():
		var shard := _shards[i]
		var away: Vector2 = shard.at - struck
		var blow := 150.0 + 330.0 * PAINT._h(i, 5) + 9000.0 / (30.0 + away.length())
		shard["speed"] = away.normalized().rotated((PAINT._h(i, 6) - 0.5) * 0.9) * blow + Vector2(0, 30.0 if hanging else -150.0)
		shard["spin"] = (PAINT._h(i, 7) - 0.5) * 15.0
		shard["life"] = FLIGHT * lerpf(0.55, 1.0, PAINT._h(i, 8))
	for layer in _layers:
		layer.queue_redraw()
	_release_contents()
	_ring_out()
	GameplayFeedback.play_at(self, "crumble", to_global(middle()), 0.45)
	broken.emit()

func _release_contents() -> void:
	if not is_instance_valid(held):
		return
	var shadow := held.get_node_or_null("GroundShadow") as CanvasItem
	if shadow != null:
		shadow.show()
	held.reparent(get_parent())
	for group in _groups:
		held.add_to_group(group)
	held.process_mode = Node.PROCESS_MODE_INHERIT
	held.reset_physics_interpolation()

func _ring_out() -> void:
	var voice := AudioStreamPlayer2D.new()
	voice.name = "Shatter"
	voice.bus = &"SFX"
	voice.stream = SHATTER
	voice.volume_db = sound_db
	voice.max_distance = 1800.0
	voice.position = middle()
	voice.finished.connect(voice.queue_free)
	add_child(voice)
	voice.play()

func _process(delta: float) -> void:
	_clock += delta
	_flash = move_toward(_flash, 0.0, delta * 2.2)
	# Moonlight breathes in the seams; the root glows only while it has something to call.
	var breath := 0.5 + 0.5 * sin(_clock * 2.1)
	var bright := lerpf(1.3, 1.95, breath) + _flash
	if is_broken:
		_age += delta
		bright = (lerpf(1.2, 2.2, breath) if _can_recall() else 0.55) + _flash
		if _age < FLIGHT + 0.1:
			_layers[1].queue_redraw()
			_layers[3].queue_redraw()
	for i in [0, 2]:
		_layers[i].modulate = Color(bright, bright * 0.90, bright * 1.05)
	queue_redraw()

func _draw() -> void:
	# A soft light behind everything; brightest in the moment it breaks.
	var breath := 0.5 + 0.5 * sin(_clock * 2.1)
	var strength := (0.20 + 0.16 * breath) if not is_broken else (0.30 * breath if _can_recall() else 0.0)
	var at := middle() if not is_broken else Vector2(0, size.y * (ROOT_GLOW if hanging else -ROOT_GLOW))
	var extent := (size if not is_broken else Vector2(size.x, 56)) * 1.9
	if strength > 0.0:
		draw_texture_rect(PAINT.GLOW, Rect2(at - extent * 0.5, extent), false, Color(0.80, 0.58, 1.0, strength))
	if _flash > 0.0:
		var burst := size * (1.6 + 1.5 * (1.0 - _flash))
		draw_texture_rect(PAINT.GLOW, Rect2(middle() - burst * 0.5, burst), false, Color(0.95, 0.85, 1.0, _flash * 0.85))
const ROOT_GLOW := 0.08

func _draw_light(layer: Node2D, front: bool) -> void:
	if not is_broken and not (front and is_instance_valid(held)):
		PAINT.light(layer, size, hanging, front, Color.WHITE)

func _draw_shards(layer: Node2D, front: bool) -> void:
	for shard in _shards:
		if shard.front != front:
			continue
		var tint := Color.WHITE
		var at: Vector2 = shard.at
		var turn := 0.0
		if not is_broken and shard.glass and is_instance_valid(held):
			tint.a = 0.34
		elif is_broken and not shard.root:
			var life := 1.0 - _age / float(shard.life)
			if life <= 0.0:
				continue
			at += (shard.speed as Vector2) * _age + Vector2(0, 560.0 * _age * _age)
			turn = float(shard.spin) * _age
			tint = Color(1.25, 1.2, 1.3, minf(1.0, life * 2.2))
		layer.draw_set_transform(at, turn)
		PAINT.draw_shard(layer, shard, tint)
	layer.draw_set_transform(Vector2.ZERO)
