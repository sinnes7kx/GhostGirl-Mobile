class_name PressurePlate
extends Area2D
## Pressed while any "heavy" body rests on it. Position is the plate's top centre.

signal changed(pressed: bool)

@export var width := 120.0
@export var surface_texture: Texture2D
var pressed := false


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


func _refresh() -> void:
	var now := false
	for body in get_overlapping_bodies():
		if body.is_in_group("heavy"):
			now = true
	if now != pressed:
		pressed = now
		GameplayFeedback.play_at(self,"plate",global_position,0.85 if pressed else 0.45)
		changed.emit(pressed)
		queue_redraw()


func _draw() -> void:
	var y := 2.0 if pressed else -4.0
	if surface_texture!=null:
		draw_texture_rect(surface_texture,Rect2(-width*0.5,y-10,width,18),false,Color(1.2,1.1,0.9) if pressed else Color.WHITE)
		return
	if pressed:
		draw_circle(Vector2(0, -6), width * 0.6, Color(0.95, 0.78, 0.88, 0.12))
	draw_rect(Rect2(-width / 2.0, y, width, 6), Color("7a6a52"))
	draw_rect(Rect2(-width / 2.0, y, width, 6), Color("e3c47e") if pressed else Color("c9a96e"), false, 2.0)
