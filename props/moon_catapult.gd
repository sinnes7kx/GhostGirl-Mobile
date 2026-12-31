extends Node2D
## Reusable, opt-in traversal launcher. Position = floor level.
## A local cast launches the player; a physical moonlight projectile hitting
## the raised crystal launches a settled crate. No timed activation window.
@export var launch_velocity := Vector2(320,-900)
@export var width := 100.0
@export var launch_players := true
@export var launch_cargo := true
@export var cargo_launch_velocity := Vector2(430,-420)
const TARGET_OFFSET := Vector2(0,-66)
@export var powered := true
const PAINT := preload("res://art/launcher_paint.gd")
const MOTION := preload("res://props/launcher_motion.gd")
var _motion := MOTION.new()
var _was_loaded := false
var launches := 0
var cargo_launches := 0
@onready var player := get_parent().get_node_or_null("Player") as Player

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if launch_cargo:
		add_to_group("moon_orb_target")
	if player != null:
		player.moon_spell_cast.connect(_on_spell)
	queue_redraw()

func enable_catapult() -> void:
	powered = true

func disable_catapult() -> void:
	powered = false

func set_powered(value: bool) -> void:
	powered = value

func _player_on_plate() -> bool:
	return player != null and absf(player.global_position.x-global_position.x)<=width*0.5 and absf(player.global_position.y-global_position.y)<=8.0

func _on_spell(_origin: Vector2,_facing: int) -> void:
	if not powered or not launch_players or not _player_on_plate():
		return
	if launch_cargo and _loaded_crate()!=null:
		return
	if player.launch_from_catapult(launch_velocity):
		launches += 1
		_fire_feedback()
		player.kick_camera(Vector2.DOWN,0.35)

func moonlight_target_position() -> Vector2:
	return to_global(TARGET_OFFSET)

func _loaded_crate() -> Crate:
	var nearest: Crate = null
	var distance := INF
	for node in get_tree().get_nodes_in_group("heavy"):
		var crate := node as Crate
		if not is_instance_valid(crate) or crate.get_parent()!=get_parent() or crate.freeze or crate.modulate.a<0.95 or crate.linear_velocity.length()>35.0:
			continue
		var offset := to_local(crate.global_position)
		if absf(offset.x)>maxf(0.0,width*0.5-Crate.SIZE*0.5) or absf(offset.y+Crate.SIZE*0.5)>8.0:
			continue
		if absf(offset.x)<distance:
			distance = absf(offset.x)
			nearest = crate
	return nearest

func can_receive_moonlight() -> bool:
	return powered and launch_cargo and _loaded_crate()!=null

func receive_moonlight() -> bool:
	if not powered or not launch_cargo:
		return false
	var crate := _loaded_crate()
	if crate==null:
		return false
	# Existing rigid-body gravity, friction and collision determine the landing.
	# Do not move, freeze or snap the crate to its intended destination.
	crate.sleeping = false
	crate.linear_velocity = cargo_launch_velocity
	cargo_launches += 1
	_fire_feedback()
	return true

func _fire_feedback() -> void:
	_motion.fire()
	GameplayFeedback.play_at(self,"launcher",global_position+Vector2(0,-6),0.85)

func _throw_direction() -> float:
	var velocity := launch_velocity if launch_players else cargo_launch_velocity
	return -1.0 if velocity.x<0.0 else 1.0

func _process(delta: float) -> void:
	var loaded := powered and ((launch_players and _player_on_plate() and player.is_on_floor()) or can_receive_moonlight())
	if loaded and not _was_loaded:
		GameplayFeedback.play_at(self,"launcher_arm",global_position,0.7,false)
	_was_loaded = loaded
	_motion.update(delta,loaded)
	queue_redraw()

func _draw() -> void:
	var direction := _throw_direction()
	var lamp := _motion.lamp(powered)
	var tint := Color.WHITE if powered else Color(0.70,0.66,0.76)
	_motion.wash(self,Vector2(0,4),width,powered)
	if launch_cargo:
		# The lens is where the horizontal moon ray arrives.
		var ready := can_receive_moonlight()
		if ready:
			draw_texture_rect(PAINT.GLOW,Rect2(TARGET_OFFSET-Vector2(38,38),Vector2(76,76)),false,Color(lamp,0.50))
		PAINT.eye(self,TARGET_OFFSET,direction,lamp if ready or _motion.flash>0.0 else Color(lamp,lamp.a*0.35),tint)
	PAINT.plate(self,Vector2.ZERO,width,direction,_motion.pose(),lamp,tint)
