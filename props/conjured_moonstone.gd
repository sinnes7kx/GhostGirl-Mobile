extends RigidBody2D
## Temporary solid moonstone. No carry/hook ownership, so expiration is safe.
const GLOW := preload("res://art/effects/moon_glow.tres")
const STONE := preload("res://art/reflections/night_glass.png")
@export var hold_seconds := 3.0
@export var released_seconds := 12.0
@export var extent := Vector2(44,44)
var age := 0.0
var released := false

func _ready() -> void:
	freeze = true
	lock_rotation = true
	collision_layer = 5
	collision_mask = 5
	continuous_cd = RigidBody2D.CCD_MODE_CAST_SHAPE
	var shape := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = extent
	shape.shape = rectangle
	add_child(shape)
	GroundShadow.under(self,extent.x*1.35,extent.y*0.5)

func _physics_process(delta: float) -> void:
	age += delta
	if not released and age >= hold_seconds:
		released = true
		freeze = false
		sleeping = false
		add_to_group("heavy")
	if age >= hold_seconds + released_seconds:
		queue_free()
	queue_redraw()

func respawn() -> void:
	queue_free()

func _draw() -> void:
	var remaining := clampf(1.0-age/maxf(0.01,hold_seconds),0.0,1.0)
	var fade := clampf((hold_seconds+released_seconds-age)/0.7,0.0,1.0)
	draw_texture_rect(GLOW,Rect2(-extent,extent*2.0),false,Color(0.65,0.45,1.0,remaining*0.55*fade))
	draw_texture_rect(STONE,Rect2(-extent*0.5,extent),false,Color(0.86,0.74,1.0,fade))
