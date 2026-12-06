extends Node2D
## Reusable, opt-in traversal launcher. Position = floor level.
## A moon cast while standing on its cradle releases a repeatable ballistic arc.
## All movement uses Player's existing collision solver.
@export var launch_velocity := Vector2(320,-900)
@export var width := 100.0
@export var powered := true
var _spring := 0.0
var launches := 0
var _deck: Texture2D
var _gear: Texture2D
var _stone: Texture2D
@onready var player := get_parent().get_node("Player") as Player

func _ready() -> void:
	_deck = load("res://art/clockwork_nave/clock_deck.png") as Texture2D
	_gear = load("res://art/clockwork_nave/background_cog.png") as Texture2D
	_stone = load("res://art/reflections/carved_stone.png") as Texture2D
	if player != null:
		player.moon_spell_cast.connect(_on_spell)
	queue_redraw()

func _on_spell(_origin: Vector2,_facing: int) -> void:
	if not powered or player == null or absf(player.global_position.x-global_position.x)>width*0.5 or absf(player.global_position.y-global_position.y)>8.0:
		return
	if player.launch_from_catapult(launch_velocity):
		launches += 1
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
