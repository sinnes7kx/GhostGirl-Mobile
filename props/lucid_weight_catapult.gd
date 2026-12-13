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
const DECK := preload("res://art/clockwork_nave/clock_deck.png")
var launches := 0
var _spent := false
var _kick := 0.0
var _flight_age := -1.0
@onready var _throw_art := get_node_or_null("ThrowDeck") as Sprite2D
@onready var _throw_rest := _throw_art.rotation if is_instance_valid(_throw_art) else 0.0
@onready var cargo := get_node_or_null(cargo_path) as Crate

func _physics_process(delta: float) -> void:
	_kick = move_toward(_kick,0.0,delta*3.0)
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
			_kick = 1.0
			_flight_age = 0.0
			GameplayFeedback.play_at(self,"support",global_position)
			fired.emit()
	if is_instance_valid(_throw_art):
		_throw_art.rotation = _throw_rest - _kick * 0.35
	queue_redraw()

func _draw() -> void:
	if is_instance_valid(_throw_art):
		return
	draw_texture_rect(DECK,Rect2(-width*0.5,-4,width,18),false,Color(0.82,0.75,1.0))
	draw_set_transform(Vector2(110,0),-_kick*0.35)
	draw_texture_rect(DECK,Rect2(-45,-4,90,18),false,Color(0.82,0.75,1.0))
	draw_set_transform(Vector2.ZERO)
