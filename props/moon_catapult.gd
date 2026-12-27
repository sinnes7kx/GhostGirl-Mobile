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
var _spring := 0.0
var launches := 0
var cargo_launches := 0
var _deck: Texture2D
var _gear: Texture2D
var _stone: Texture2D
@onready var player := get_parent().get_node_or_null("Player") as Player

func _ready() -> void:
	_deck = load("res://art/clockwork_nave/clock_deck.png") as Texture2D
	_gear = load("res://art/clockwork_nave/background_cog.png") as Texture2D
	_stone = load("res://art/reflections/carved_stone.png") as Texture2D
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

func _on_spell(_origin: Vector2,_facing: int) -> void:
	if not powered or not launch_players or player == null or absf(player.global_position.x-global_position.x)>width*0.5 or absf(player.global_position.y-global_position.y)>8.0:
		return
	if launch_cargo and _loaded_crate()!=null:
		return
	if player.launch_from_catapult(launch_velocity):
		launches += 1
		_fire_feedback()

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
	_spring = 1.0
	GameplayFeedback.play_at(self,"support",global_position+Vector2(0,-12),0.70)

func _process(delta: float) -> void:
	_spring = move_toward(_spring,0.0,delta*3.0)
	queue_redraw()

func _draw() -> void:
	var ink := Color("dfc8f2") if powered else Color("716378")
	if _stone != null:
		draw_texture_rect(_stone,Rect2(-width*0.5,2,width,25),false,Color(0.82,0.76,0.8))
	if _gear != null:
		draw_set_transform(Vector2(0,12),_spring*0.8)
		draw_texture_rect(_gear,Rect2(-21,-21,42,42),false,Color(0.85,0.77,0.7))
		draw_set_transform(Vector2.ZERO)
	if _deck != null:
		draw_texture_rect(_deck,Rect2(-width*0.5,-4,width,18),false)
	draw_line(Vector2(-width*0.5+5,-5),Vector2(width*0.5-5,-5),ink,2.0,true)
	var direction := signf(launch_velocity.x)
	draw_arc(Vector2(0,-19),13,PI,TAU,24,ink,1.4,true)
	draw_line(Vector2(-direction*7,-19),Vector2(direction*7,-33),ink,2,true)
	draw_line(Vector2(direction*7,-33),Vector2(direction*7,-24),ink,1.5,true)
	draw_line(Vector2(direction*7,-33),Vector2(-direction*2,-33),ink,1.5,true)
	if powered:
		draw_circle(Vector2(0,-12),24,Color(0.74,0.53,0.96,0.08+_spring*0.10))
	if launch_cargo:
		# Visible raised target at the same height as the horizontal moon ray.
		var ready := can_receive_moonlight()
		var target := TARGET_OFFSET
		var crystal_ink := Color("ecd1ff") if ready else Color("81708d")
		draw_line(Vector2(0,-34),target+Vector2(0,14),Color("8b7569"),3,true)
		draw_circle(target,18,Color("282031"))
		draw_arc(target,17,0,TAU,32,Color("b79b7e"),2,true)
		draw_colored_polygon(PackedVector2Array([target+Vector2(0,-11),target+Vector2(7,0),target+Vector2(0,11),target+Vector2(-7,0)]),crystal_ink)
		if ready:
			draw_circle(target,22,Color(0.75,0.57,0.97,0.10))
