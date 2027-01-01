class_name Updraft
extends Area2D
## A column of rising air with almost no gravity. She and any loose weight float
## up it and hover just above the top, so a ledge level with the top is reachable.
## Position is the middle of the grate, on the floor.
const PAINT := preload("res://kit/kit_paint.gd")
const HOVER := 24.0      ## feet rest this far above the column's top
const REACH := 48.0      ## how far above the top the air still holds
const EASE := 110.0      ## distance over which the climb slows to a hover
@export var size := Vector2(128, 384)
@export_range(60.0, 900.0, 10.0) var rise_speed := 340.0
## How quickly the air catches something falling into it.
@export_range(400.0, 8000.0, 50.0) var catch_strength := 2600.0
@export var lift_player := true
@export var lift_objects := true
@export var powered := true
var _light := 0.0
var _clock := 0.0

func _ready() -> void:
	z_index = -1
	collision_layer = 0
	collision_mask = 2 | 4
	var shape := get_node_or_null("CollisionShape2D") as CollisionShape2D
	if shape == null:
		shape = CollisionShape2D.new()
		shape.name = "CollisionShape2D"
		add_child(shape)
	var rect := RectangleShape2D.new()
	rect.size = Vector2(size.x, size.y + REACH)
	shape.shape = rect
	shape.position = Vector2(0, -rect.size.y * 0.5)
	_light = 1.0 if powered else 0.0
	body_entered.connect(_on_entered)

func set_powered(value: bool) -> void:
	if powered == value:
		return
	powered = value
	GameplayFeedback.play_at(self, "support" if powered else "spell_miss", global_position, 0.6, false)
	if powered:
		for body in get_overlapping_bodies():
			if body is RigidBody2D:
				(body as RigidBody2D).sleeping = false

func is_powered() -> bool:
	return powered

func _on_entered(body: Node2D) -> void:
	if powered and body is Player and lift_player:
		GameplayFeedback.play_at(self, "support", body.global_position, 0.45, false)

func _climb(feet: float, now: float, delta: float) -> float:
	var below := feet + size.y + HOVER + 4.0 * sin(_clock * 2.2)
	return move_toward(now, -rise_speed * clampf(below / EASE, -0.35, 1.0), catch_strength * delta)

func _physics_process(delta: float) -> void:
	_clock += delta
	if not powered:
		return
	for body in get_overlapping_bodies():
		if body is Player:
			_lift_player(body as Player, delta)
		elif body is RigidBody2D and lift_objects:
			_lift_weight(body as RigidBody2D, delta)

func _lift_player(player: Player, delta: float) -> void:
	if not lift_player or player._fading or player.hook_state == Player.Hook.SWINGING:
		return
	# A throw or a fling ends here: the air gives her steering back.
	player._catapult_active = false
	var speed := _climb(to_local(player.global_position).y, player.velocity.y, delta)
	# She adds her own gravity when she moves; take exactly that away again.
	var pull := player.rise_gravity if speed < 0.0 else player.fall_gravity
	player.velocity.y = speed - pull * delta

func _lift_weight(body: RigidBody2D, delta: float) -> void:
	if body.freeze or body.get("_respawning") == true:
		return
	body.sleeping = false
	var speed := _climb(to_local(body.global_position).y + Crate.SIZE * 0.5, body.linear_velocity.y, delta)
	body.linear_velocity = Vector2(move_toward(body.linear_velocity.x, 0.0, 160.0 * delta), speed - body.get_gravity().y * body.gravity_scale * delta)

func _process(delta: float) -> void:
	_light = move_toward(_light, 1.0 if powered else 0.0, delta * 3.0)
	queue_redraw()

func _draw() -> void:
	PAINT.updraft(self, size, _clock, _light)
