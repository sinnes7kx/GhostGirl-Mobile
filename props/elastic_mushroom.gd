class_name ElasticMushroom
extends StaticBody2D
## Elastic cap: contact-driven launch, with independent player/cargo tuning.
signal bounced(body: Node2D)
@export var width := 112.0
@export var player_enabled := true
@export var cargo_enabled := true
@export_range(0.0,500.0,5.0) var air_steering := 0.0
@export var player_impulse := Vector2(280,-780)
## Cargo on the left or right half is launched away from the seam.
@export var split_cargo_direction := false
@export var cargo_impulse := Vector2(420,-550)
@export var cap_texture: Texture2D
@export var stem_texture: Texture2D
@export var glow_tint := Color(0.65,0.42,0.95)
const STONE := preload("res://props/conjured_moonstone.gd")
const GLOW := preload("res://art/effects/moon_glow.tres")
var bounces := 0
var _compression := 0.0
var _pulse := 0.0
var _contacts: Dictionary = {}
var _light_energy := 0.48
@onready var _cap_light := get_node_or_null("CapLight") as Sprite2D
@onready var _cap_art := get_node_or_null("CapArtwork") as TextureRect
var _art_origin := Vector2.ZERO
var _art_scale := Vector2.ONE

func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	var shape := get_node_or_null("CollisionShape2D") as CollisionShape2D
	if shape == null:
		shape = CollisionShape2D.new()
		shape.name = "CollisionShape2D"
		add_child(shape)
	var rectangle := RectangleShape2D.new()
	rectangle.size = Vector2(width,16)
	shape.shape = rectangle
	shape.position = Vector2(0,8)
	if is_instance_valid(_cap_art):
		_art_origin = _cap_art.position
		_art_scale = _cap_art.scale


func _physics_process(delta: float) -> void:
	_compression = lerpf(_compression,0.0,1.0-exp(-9.0*delta))
	_pulse = fposmod(_pulse + delta * 2.0,TAU)
	var current: Dictionary = {}
	if player_enabled:
		var p := get_parent().get_node_or_null("Player") as Player
		if is_instance_valid(p):
			var offset := to_local(p.global_position)
			if p.is_on_floor() and absf(offset.x)<width*0.5 and absf(offset.y)<4.0:
				current[p.get_instance_id()] = true
				if not _contacts.has(p.get_instance_id()) and p.launch_from_catapult(player_impulse,air_steering):
					p.punch_squash(0.85)
					p.kick_camera(Vector2.DOWN,0.32)
					_bounce(p)
	if cargo_enabled:
		for node in get_tree().get_nodes_in_group("heavy"):
			var body := node as RigidBody2D
			if not is_instance_valid(body) or body.get_parent()!=get_parent() or body.freeze:
				continue
			if not body is Crate and body.get_script()!=STONE:
				continue
			var offset := to_local(body.global_position)
			if absf(offset.x)>width*0.5-12.0 or absf(offset.y+22.0)>6.0 or body.linear_velocity.y < -10.0:
				continue
			current[body.get_instance_id()] = true
			if not _contacts.has(body.get_instance_id()):
				body.sleeping = false
				var launch := cargo_impulse
				if split_cargo_direction:
					launch.x = absf(cargo_impulse.x) * (-1.0 if offset.x < 0.0 else 1.0)
				body.linear_velocity = launch
				_bounce(body)
	_contacts = current
	if is_instance_valid(_cap_art):
		var strength := 1.0 if player_enabled or cargo_enabled else 0.60
		_cap_art.self_modulate = Color(strength,strength,strength,1)
		_cap_art.position = _art_origin + Vector2(0,4.0 * _compression)
		_cap_art.scale = _art_scale * Vector2(1.0,1.0 - 0.14 * _compression)
	if is_instance_valid(_cap_light):
		var target := 0.92 if player_enabled or cargo_enabled else 0.38
		_light_energy = lerpf(_light_energy,target,1.0-exp(-6.0*delta))
		_cap_light.self_modulate = Color(glow_tint, _light_energy * (0.76 + 0.18 * sin(_pulse)) + _compression * 0.36)
	queue_redraw()

func _bounce(body: Node2D) -> void:
	bounces += 1
	_compression = 1.0
	GameplayFeedback.play_at(self,"support",global_position,0.7)
	bounced.emit(body)

func _draw() -> void:
	var squash := _compression * 5.0
	var power := 1.0 if player_enabled or cargo_enabled else 0.58
	var breath := (0.78 + 0.22 * sin(_pulse)) * power
	draw_texture_rect(GLOW,Rect2(-width * 0.88,-28,width * 1.76,76),false,Color(glow_tint,0.22 * breath + _compression * 0.22))
	if stem_texture!=null:
		draw_texture_rect(stem_texture,Rect2(-width*0.22,8,width*0.44,42),false)
	if is_instance_valid(_cap_art):
		pass
	elif cap_texture!=null:
		var height := width * float(cap_texture.get_height()) / float(cap_texture.get_width())
		draw_texture_rect(cap_texture,Rect2(-width*0.5,-2+squash,width,height-squash),false,Color(power,power,power,1.0).lerp(Color(glow_tint.lightened(0.40),1.0),breath * 0.15))
	else:
		var cap := Rect2(-width*0.5,-3+squash,width,11)
		draw_rect(cap,Color("282034"))
		draw_line(cap.position,cap.position + Vector2(width,0),Color(glow_tint,power * 0.75),2.0,true)
	draw_texture_rect(GLOW,Rect2(-width*0.65,-38,width*1.3,70),false,Color(glow_tint,breath * 0.30 + _compression * 0.32))
	if split_cargo_direction:
		draw_line(Vector2(0,-3),Vector2(0,12),Color("f3dbff"),2.0,true)
		for side in [-1.0,1.0]:
			var tip := Vector2(side * width * 0.35,-8)
			var tail := Vector2(-side * 8.0,4)
			draw_polyline(PackedVector2Array([tip + tail,tip,tip + Vector2(tail.x,-tail.y)]),Color("eae1ff"),1.8,true)
