class_name LucidWeightCatapult
extends Node2D
## A dropped moonstone supplies the weight; a real rigid body receives the launch.
signal fired
@export var launch_velocity := Vector2(420,-550)
@export var width := 100.0
@export var cargo_path: NodePath
@export var reload_missed_cargo := false
@export var retry_seconds := 2.4
const STONE := preload("res://props/conjured_moonstone.gd")
const PAINT := preload("res://art/launcher_paint.gd")
const MOTION := preload("res://props/launcher_motion.gd")
const THROW_X := 110.0
const THROW_WIDTH := 90.0
var launches := 0
var _spent := false
var _motion := MOTION.new()
var _pressed := false
var _lamps: Array[Sprite2D] = []
var _flight_age := -1.0
@onready var _weight_art := get_node_or_null("WeightDeck") as Sprite2D
@onready var _throw_art := get_node_or_null("ThrowDeck") as Sprite2D
@onready var cargo := get_node_or_null(cargo_path) as Crate

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if not _has_painted_decks():
		return
	_throw_art.flip_h = launch_velocity.x<0.0
	# The lamps are a second picture over each deck, so they can be tinted.
	for deck: Sprite2D in [_weight_art,_throw_art]:
		var lamps := Sprite2D.new()
		lamps.name = "Lamps"
		lamps.texture = PAINT.PAD_GLOW if deck==_weight_art else PAINT.PLATE_GLOW
		lamps.hframes = deck.hframes
		lamps.vframes = deck.vframes
		lamps.offset = deck.offset
		lamps.flip_h = deck.flip_h
		deck.add_child(lamps)
		_lamps.append(lamps)

func _has_painted_decks() -> bool:
	return is_instance_valid(_weight_art) and is_instance_valid(_throw_art) and _weight_art.texture==PAINT.PAD and _throw_art.texture==PAINT.PLATE

func _physics_process(delta: float) -> void:
	if reload_missed_cargo and _flight_age >= 0.0 and is_instance_valid(cargo) and not cargo.freeze:
		_flight_age += delta
		if _flight_age > retry_seconds:
			_flight_age = -1.0
			cargo.respawn()
	var loaded := false
	for body in get_tree().get_nodes_in_group("heavy"):
		if body.get_parent()!=get_parent() or body.get_script()!=STONE:
			continue
		var stone := body as RigidBody2D
		var offset := to_local(stone.global_position)
		if absf(offset.x)<=width*0.5-22.0 and absf(offset.y+22.0)<=8.0 and not stone.freeze:
			loaded = true
			break
	if not loaded:
		_spent = false
	elif not _spent and is_instance_valid(cargo) and not cargo.freeze and not cargo._respawning:
		var offset := to_local(cargo.global_position)
		if absf(offset.x-110.0)<30.0 and absf(offset.y+22.0)<8.0 and cargo.linear_velocity.length()<35.0:
			_spent = true
			launches += 1
			cargo.sleeping = false
			cargo.linear_velocity = launch_velocity
			_motion.fire()
			_flight_age = 0.0
			GameplayFeedback.play_at(self,"launcher",to_global(Vector2(THROW_X,-6)),0.85)
			fired.emit()
	if loaded and not _pressed:
		GameplayFeedback.play_at(self,"launcher_arm",global_position,0.8,false)
	_pressed = loaded
	_motion.update(delta,_cargo_waiting())
	_show_pose()
	queue_redraw()

func _cargo_waiting() -> bool:
	if not is_instance_valid(cargo) or cargo.freeze:
		return false
	var offset := to_local(cargo.global_position)
	return absf(offset.x-THROW_X)<30.0 and absf(offset.y+22.0)<8.0

func _show_pose() -> void:
	if _lamps.is_empty():
		return
	_weight_art.frame = 1 if _pressed else 0
	_throw_art.frame = _motion.pose()
	for i in 2:
		_lamps[i].frame = [_weight_art,_throw_art][i].frame
	_lamps[0].self_modulate = MOTION.ARMED if _pressed else Color(MOTION.REST,0.7)
	_lamps[1].self_modulate = _motion.lamp(true)

func _draw() -> void:
	_motion.wash(self,Vector2(THROW_X,4),THROW_WIDTH,true)
	if not _lamps.is_empty():
		return
	PAINT.pad(self,_pressed,MOTION.ARMED if _pressed else Color(MOTION.REST,0.7))
	PAINT.plate(self,Vector2(THROW_X,0),THROW_WIDTH,-1.0 if launch_velocity.x<0.0 else 1.0,_motion.pose(),_motion.lamp(true))
