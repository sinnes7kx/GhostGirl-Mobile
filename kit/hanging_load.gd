class_name HangingLoad
extends Node2D
## A weight on a chain. Her spell on the weight itself pushes it along the rail,
## one stop, the way the spell flies. Her spell on the amethyst link cuts it loose.
## The spell takes the straightest shot, so where she stands decides which it is:
## level with the weight she pushes it, level with the link she cuts it.
## Position is the ceiling above the first stop.
##
## Nothing can be lost: out of a pit the weight returns to its chain, and a spell on
## the loose end calls it back from anywhere but a plate it is pressing.
signal cut
signal pushed(stop: int)
signal rehung
const PAINT := preload("res://kit/moon_paint.gd")
const HELD := preload("res://kit/held_piece.gd")
const REACH := preload("res://kit/spell_reach.gd")
const MOTION := preload("res://effects/cosmetic_motion.gd")
const SHATTER := preload("res://audio/crystal_shatter.wav")
const SPARKS := preload("res://effects/spark_burst.gd")
const STONE := preload("res://art/clockwork_nave/sacristy_stone.png")
const LINK_UP := 48.0        ## the link sits this far above the weight
const GLIDE := 150.0         ## speed along the rail
@export var contents: PackedScene
## From the ceiling to the top of the weight.
@export_range(80.0, 1200.0, 4.0) var chain_length := 200.0
## Places it can hang along the rail, in tiles from its position. One means no rail.
@export var stops := PackedFloat32Array([0.0])
@export var start_stop := 0
@export var cuttable := true
@export var recallable := true
var stop := 0
var is_cut := false
var held: Node2D
var _at := 0.0
var _speed := 0.0
var _sway := Vector2.ZERO
var _pivot: Node2D
var _link: MoonTarget
var _home := Vector2.ZERO
var _away := false
var _landed := false
var _age := 0.0
var _clock := 0.0
var _flash := 0.0
var _extent := Vector2(70, 70)
var _noise: Node

func _ready() -> void:
	add_to_group("moon_orb_target")
	PAINT.soften(self)
	if stops.is_empty():
		stops = PackedFloat32Array([0.0])
	stop = clampi(start_stop, 0, stops.size() - 1)
	_at = stops[stop] * 64.0
	_pivot = Node2D.new()
	_pivot.name = "Chain"
	_pivot.position.x = _at
	_pivot.draw.connect(_draw_chain)
	add_child(_pivot)
	held = HELD.hold(_pivot, contents, Vector2.ZERO)
	if held is Crate:
		_extent = Vector2.ONE * Crate.SIZE
	elif held != null and held.get("size") is Vector2:
		_extent = held.get("size")
	if held is CharacterBody2D:
		# Heavy blocks are bodies without a picture; rooms give them one.
		var face := Sprite2D.new()
		face.name = "PaintedStone"
		face.texture = PAINT.soft(STONE)
		PAINT.soften(face)
		face.scale = Vector2.ONE * (_extent.y / STONE.get_height())
		face.position = Vector2(0, -_extent.y * 0.5)
		held.add_child(face)
	if held != null:
		held.position = _seat()
		held.set("_home", held.global_position)
		_home = held.global_position
	if cuttable:
		_make_link.call_deferred()

func _make_link() -> void:
	_link = MoonTarget.new()
	_link.show_marker = false
	_link.name = name + "Link"
	_link.action = _cut_or_recall
	_link.condition = _link_ready
	_link.position = _link_place()
	get_parent().add_child(_link)

func _exit_tree() -> void:
	if is_instance_valid(_link):
		_link.queue_free()

func is_powered() -> bool:
	return is_cut

## Where the weight's own origin hangs: crates count from their middle, blocks from their foot.
func _seat() -> Vector2:
	return Vector2(0, chain_length + _extent.y * (0.5 if held is Crate else 1.0))

func _link_place() -> Vector2:
	return position + Vector2(_at, chain_length - LINK_UP)

func moving() -> bool:
	return not is_equal_approx(_at, stops[stop] * 64.0)

func can_receive_moonlight() -> bool:
	return stops.size() > 1 and not is_cut and not moving()

func moonlight_target_position() -> Vector2:
	var rect := Rect2(_at - _extent.x * 0.5, chain_length, _extent.x, _extent.y).grow(-12.0)
	return to_global(REACH.nearest(rect, to_local(REACH.source(self))))

func receive_moonlight() -> bool:
	if not can_receive_moonlight():
		return false
	var way := REACH.heading(self)
	var next := clampi(stop + int(way), 0, stops.size() - 1)
	_sway.y += -1.5 * way
	_flash = 0.6
	GameplayFeedback.play_at(self, "creak", moonlight_target_position(), 1.0, false)
	if next != stop:
		stop = next
		pushed.emit(stop)
	return true

func _link_ready() -> bool:
	return can_recall() if is_cut else not moving()

func can_recall() -> bool:
	if not is_cut or not recallable or _age < 0.8 or not is_instance_valid(held) or held.get("_respawning") == true:
		return false
	var player := get_parent().get_node_or_null("Player") as Player
	if player != null and (player.carried == held or player.hook_target == held):
		return false
	for sibling in get_parent().get_children():
		if sibling is PressurePlate and (sibling as PressurePlate).get_overlapping_bodies().has(held):
			return false
	return true

func _cut_or_recall() -> void:
	if is_cut:
		_hang_again()
		return
	is_cut = true
	_flash = 1.0
	_age = 0.0
	_away = false
	_landed = false
	_sway = Vector2.ZERO
	_pivot.rotation = 0.0
	_pivot.queue_redraw()
	if is_instance_valid(held):
		HELD.let_go(held, get_parent())
		if held is CharacterBody2D:
			held.collision_layer &= ~1
	var voice := AudioStreamPlayer2D.new()
	voice.name = "Snap"
	voice.bus = &"SFX"
	voice.stream = SHATTER
	voice.volume_db = -17.0
	voice.max_distance = 1800.0
	voice.position = to_local(_link.global_position)
	voice.finished.connect(voice.queue_free)
	add_child(voice)
	voice.play()
	GameplayFeedback.play_at(self, "chain", _link.global_position, 1.0, false)
	SPARKS.strike(get_parent(), _link.global_position, Vector2.DOWN, Color("dcc0ff"), 0.8)
	cut.emit()

func _hang_again() -> void:
	is_cut = false
	_flash = 1.0
	if held is CharacterBody2D:
		held.collision_layer |= 1
	HELD.take_back(held, _pivot, _seat())
	_pivot.queue_redraw()
	GameplayFeedback.play_at(self, "chain", _link.global_position, 1.0, false)
	rehung.emit()

func _physics_process(delta: float) -> void:
	var goal := stops[stop] * 64.0
	var before := _speed
	if moving():
		# Quick to start, and slowing before the stop so that it settles there.
		_speed = move_toward(_speed, signf(goal - _at) * minf(GLIDE, 24.0 + absf(goal - _at) * 3.0), 420.0 * delta)
		_at = move_toward(_at, goal, absf(_speed) * delta)
	else:
		_speed = 0.0
	if not is_cut:
		_sway = MOTION.spring(_sway, 0.0, delta, 22.0, 1.9)
		_sway.y += (_speed - before) * 0.0022
		_pivot.rotation = _sway.x
	_pivot.position.x = _at
	if is_instance_valid(_link):
		_link.position = _link_place()
	if _noise == null and moving():
		_noise = preload("res://effects/moving_sound.gd").ride(self)
	if _noise != null:
		_noise.call("moving", moving(), 0.5)
	if is_cut and is_instance_valid(held):
		_follow_fall(delta)

func _follow_fall(delta: float) -> void:
	_age += delta
	if held is CharacterBody2D and not _landed and (held as CharacterBody2D).is_on_floor():
		_landed = true
		GameplayFeedback.play_at(self, "crate", held.global_position, 1.0)
	# It falls past her rather than pressing her into the floor, and is solid again
	# once it lies still and she has stepped out of it.
	if held is CharacterBody2D and _landed and not (held.collision_layer & 1) and not _over_her():
		held.collision_layer |= 1
	var home := held.global_position.distance_to(_home)
	_away = _away or home > 90.0
	# Only a pit sends it to where it began, and there is nothing to hold it there.
	if _away and home < 24.0 and held.get("_respawning") != true:
		var player := get_parent().get_node_or_null("Player") as Player
		if player == null or player.carried != held:
			_hang_again()

func _over_her() -> bool:
	var her := get_parent().get_node_or_null("Player") as Player
	if her == null:
		return false
	var apart := her.global_position - held.global_position
	return absf(apart.x) < _extent.x * 0.5 + 18.0 and apart.y > -_extent.y + 2.0 and apart.y < 82.0

func _process(delta: float) -> void:
	_clock += delta
	_flash = move_toward(_flash, 0.0, delta * 2.0)
	_pivot.queue_redraw()
	queue_redraw()

func _draw() -> void:
	if stops.size() > 1:
		PAINT.rail(self, stops[0] * 64.0, stops[-1] * 64.0)

func _draw_chain() -> void:
	var breath := 0.5 + 0.5 * sin(_clock * 2.1)
	var bright := lerpf(1.3, 1.95, breath) + _flash
	var link := chain_length - LINK_UP
	PAINT.load_chain(_pivot, chain_length + 3.0, link if cuttable else 0.0, not is_cut, bright)
	if not is_cut and _flash > 0.0:
		PAINT.glow(_pivot, Vector2(0, chain_length + _extent.y * 0.5), _extent * 3.0, Color(0.85, 0.7, 1.0, _flash * 0.6))
	if is_cut:
		# The loose end glows for as long as it has something to call.
		if can_recall():
			PAINT.glow(_pivot, Vector2(0, link - 10.0), Vector2(90, 90), Color(0.80, 0.58, 1.0, 0.25 + 0.25 * breath))
		if _flash > 0.0:
			PAINT.glow(_pivot, Vector2(0, link), Vector2.ONE * (110.0 + 150.0 * (1.0 - _flash)), Color(0.95, 0.85, 1.0, _flash * 0.9))
