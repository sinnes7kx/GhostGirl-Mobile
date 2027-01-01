extends RigidBody2D
## Temporary solid moonstone. No carry/hook ownership, so expiration is safe.
const GLOW := preload("res://art/effects/moon_glow.tres")
const STONE := preload("res://art/clockwork_nave/sacristy_stone.png")
@export var hold_seconds := 3.0
@export var released_seconds := 12.0
@export var extent := Vector2(44,44)
var age := 0.0
var released := false

func _ready() -> void:
	freeze = true
	add_to_group("conjured")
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
	# Carved moonlight: bright while it hangs, settling into violet stone as it grows heavy.
	var hum := 0.5+0.5*sin(age*5.0)
	draw_texture_rect(GLOW,Rect2(-extent*1.25,extent*2.5),false,Color(0.72,0.55,1.0,(0.30+remaining*(0.45+0.12*hum))*fade))
	draw_texture_rect(STONE,Rect2(-extent*0.5,extent),false,Color(1.30+0.55*remaining,1.12+0.55*remaining,1.75+0.45*remaining,fade))
	draw_rect(Rect2(-extent*0.5,extent),Color(0.93,0.84,1.0,(0.35+0.6*remaining)*fade),false,1.6)
