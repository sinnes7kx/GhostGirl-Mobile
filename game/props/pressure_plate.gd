class_name PressurePlate
extends Area2D
## Pressed while any "heavy" body rests on it. Position is the plate's top centre.

signal changed(pressed: bool)

@export var width := 120.0
@export var surface_texture: Texture2D
var pressed := false
const LIGHT := preload("res://effects/interaction_light.gd")
var _contact_light := 0.0


func _ready() -> void:
	monitoring = true
	collision_mask = 4
	var shape := get_node_or_null("CollisionShape2D") as CollisionShape2D
	if shape==null:
		shape = CollisionShape2D.new()
		shape.name = "CollisionShape2D"
		add_child(shape)
	var rect := RectangleShape2D.new()
	rect.size = Vector2(width, 24)
	shape.shape = rect
	shape.position = Vector2(0, -12)
	body_entered.connect(func(_b: Node) -> void: _refresh())
	body_exited.connect(func(_b: Node) -> void: _refresh())
	set_process(false)


func _refresh() -> void:
	var now := false
	for body in get_overlapping_bodies():
		if body.is_in_group("heavy"):
			now = true
	if now != pressed:
		pressed = now
		set_process(true)
		GameplayFeedback.play_at(self,"plate",global_position,0.85 if pressed else 0.45)
		changed.emit(pressed)
		queue_redraw()


func _process(delta: float) -> void:
	var target := 1.0 if pressed else 0.0
	_contact_light = LIGHT.approach(_contact_light,target,delta,0.16 if pressed else 0.40)
	queue_redraw()
	if is_equal_approx(_contact_light,target):
		set_process(false)

func _draw() -> void:
	var light := smoothstep(0.0,1.0,_contact_light)
	var y := lerpf(-4.0,2.0,light)
	if light>0.0:
		LIGHT.halo(self,Vector2(0,-5),Vector2(width*1.6,52),Color("e6c399"),light*0.60)
		for side in [-1.0,1.0]:
			LIGHT.diamond(self,Vector2(width*0.42*side,-8),2.0,Color("f7dfb3",light*0.8))
	if surface_texture!=null:
		draw_texture_rect(surface_texture,Rect2(-width*0.5,y-10,width,18),false,Color.WHITE.lerp(Color(1.2,1.1,0.9),light))
		return
	draw_rect(Rect2(-width / 2.0, y, width, 6), Color("7a6a52"))
	draw_rect(Rect2(-width / 2.0, y, width, 6), Color("c9a96e").lerp(Color("e3c47e"),light), false, 2.0)
