class_name Crate
extends RigidBody2D
## A light carved crate: hook-pullable, carryable, throwable, heavy enough for a plate.
## Ordinary plates accept grounded players too; dedicated cargo sockets opt out.

const SIZE := 44.0
const SOLID := 1 | 4 | 8 | 64  ## masonry, other keepsakes, bars, light bridges
const LIGHT := preload("res://effects/interaction_light.gd")
var _selection_light := 0.0
var _selection_clock := 0.0
@export_range(0.0,1.0,0.05) var friction := 1.0
@export_range(0.0,1.0,0.05) var bounce := 0.0
@export var surface_texture: Texture2D
@export_enum("Gothic","Aztec") var prop_biome := "Gothic"
const PAINT := preload("res://art/biome_prop_paint.gd")
var _weight_paint: Texture2D

var highlighted := false:
	set(v):
		if highlighted==v:
			return
		highlighted = v
		set_process(true)
		queue_redraw()
var _home := Vector2.ZERO
var _respawning := false


func _ready() -> void:
	_weight_paint = PAINT.art("weight",prop_biome,surface_texture)
	_home = global_position
	add_to_group("hook_target")
	add_to_group("carryable")
	add_to_group("heavy")
	collision_layer = 4
	collision_mask = SOLID
	lock_rotation = true
	continuous_cd = RigidBody2D.CCD_MODE_CAST_RAY
	physics_material_override = PhysicsMaterial.new()
	physics_material_override.friction = friction
	physics_material_override.bounce = bounce
	var shape := get_node_or_null("CollisionShape2D") as CollisionShape2D
	if shape==null:
		shape = CollisionShape2D.new()
		shape.name = "CollisionShape2D"
		add_child(shape)
	var rect := RectangleShape2D.new()
	rect.size = Vector2(SIZE, SIZE)
	shape.shape = rect
	set_process(highlighted)

func _process(delta: float) -> void:
	_selection_clock += delta
	_selection_light = LIGHT.approach(_selection_light,1.0 if highlighted else 0.0,delta,0.20 if highlighted else 0.32)
	queue_redraw()
	if not highlighted and _selection_light<=0.0:
		set_process(false)

func start_pull() -> void:
	_set_held(true)


func stop_pull() -> void:
	_set_held(false)


func set_carried(on: bool) -> void:
	_set_held(on)
	if on:
		remove_from_group("hook_target")
	else:
		add_to_group("hook_target")


func _set_held(on: bool) -> void:
	freeze_mode = RigidBody2D.FREEZE_MODE_KINEMATIC
	freeze = on
	collision_layer = 0 if on else 4
	collision_mask = 0 if on else SOLID
	linear_velocity = Vector2.ZERO
	sleeping = false


## Fell into a pit: return to where the room placed it, so the room never soft-locks.
func respawn() -> void:
	if _respawning:
		return
	_respawning = true
	call_deferred("set_carried", false)  # called from a physics callback
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.2)
	tw.tween_callback(func() -> void:
		PhysicsServer2D.body_set_state(get_rid(), PhysicsServer2D.BODY_STATE_TRANSFORM, Transform2D(0.0, _home))
		global_position = _home
		linear_velocity = Vector2.ZERO)
	tw.tween_property(self, "modulate:a", 1.0, 0.3)
	tw.tween_callback(func() -> void: _respawning = false)


func _draw() -> void:
	var h := SIZE / 2.0
	var light := smoothstep(0.0,1.0,_selection_light)
	if light>0.0:
		LIGHT.halo(self,Vector2.ZERO,Vector2(94,94),Color("e9b9d8"),light*0.52)
		for i in 4:
			var point := Vector2.from_angle(PI*0.25+float(i)*PI*0.5)*39.0
			LIGHT.diamond(self,point,1.75,Color("f3d9ee",light*(0.72+0.22*sin(_selection_clock*3.1))))
	var image := _weight_paint if _weight_paint!=null else PAINT.art("weight",prop_biome,surface_texture)
	var rect := Rect2(-h,-h,SIZE,SIZE)
	if surface_texture==null and PAINT.installed("weight",prop_biome)==image:
		rect = PAINT.weight_rect(image,SIZE)
	draw_texture_rect(image,rect,false,Color.WHITE.lerp(Color(1.12,1.06,1.16),light))
