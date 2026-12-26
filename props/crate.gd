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
const MOTION := preload("res://effects/cosmetic_motion.gd")
const TRAIL := preload("res://effects/motion_trail.gd")
const HARD_KNOCK := 130.0          ## change of speed in one tick that is heard and seen
var _trail: Node2D
var _speed_before := Vector2.ZERO
var _at_before := Vector2.ZERO
var _lean := Vector2.ZERO          ## angle and its speed: it tips into its flight
var _give := Vector2.ZERO          ## how much it is pressed flat, and that speed
var _quiet := 0.0                  ## no second knock from the same landing
var _painted: Dictionary = {}      ## child pictures and where they belong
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
	_at_before = global_position
	set_notify_transform(true)
	_trail = TRAIL.new()
	_trail.name = "MotionTrail"
	add_child(_trail)
	GroundShadow.under(self,SIZE*1.6,SIZE*0.5)
	_find_painted.call_deferred()

## Put somewhere else (a looking glass, an echo dial), it is there at once and does not slide across the room.
func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSFORM_CHANGED and global_position.distance_to(_at_before) > 90.0:
		_at_before = global_position
		reset_physics_interpolation()

## Rooms fit their own pictures in a deferred step of the same frame, so wait it out.
func _find_painted() -> void:
	await get_tree().process_frame
	for child in get_children():
		if child is Sprite2D and String(child.name).begins_with("Painted"):
			_painted[child] = child.transform

## Weight, for the eye and ear only: nothing here touches the body or its collision.
func _physics_process(delta: float) -> void:
	var moved := (global_position-_at_before)/maxf(delta,0.0001)
	_at_before = global_position
	_quiet = maxf(0.0,_quiet-delta)
	if not freeze and not _respawning:
		var along := _speed_before.normalized()
		var knock := (_speed_before-linear_velocity).dot(along)
		if knock>HARD_KNOCK and _quiet<=0.0:
			_knocked(along,clampf((knock-60.0)/620.0,0.25,1.0))
	_speed_before = Vector2.ZERO if freeze else linear_velocity
	if moved.length()>4000.0:
		moved = Vector2.ZERO
		reset_physics_interpolation()
	_trail.follow(global_position,moved.length())
	# Carried, it lags behind her hands; in the air it tips the way it flies.
	var tip := clampf(-moved.x*0.00030,-0.09,0.09) if freeze else (clampf(linear_velocity.x*0.00055,-0.30,0.30) if absf(linear_velocity.y)>40.0 else 0.0)
	_lean = MOTION.spring(_lean,tip,delta,260.0,17.0)
	_give = MOTION.spring(_give,0.0,delta,520.0,19.0)
	_show_weight()

func _knocked(along: Vector2, strength: float) -> void:
	_quiet = 0.12
	_give.y += 5.2*strength*(1.0 if absf(along.y)>=absf(along.x) else -1.0)
	_lean.y += (3.0 if along.x>=0.0 else -3.0)*strength
	GameplayFeedback.play_at(self,"crate",global_position+along*SIZE*0.5,strength)
	var player := get_parent().get_node_or_null("Player") if get_parent()!=null else null
	if player is Player and strength>0.45:
		(player as Player).kick_camera(along,strength*0.8)

## It turns about its lower edge, so tipping never pushes a corner into the floor.
func weight_transform() -> Transform2D:
	var press := clampf(_give.x,-0.22,0.22)
	var foot := Transform2D(0.0,Vector2(0,SIZE*0.5))
	return foot*Transform2D(_lean.x,Vector2(1.0+press*0.7,1.0-press),0.0,Vector2.ZERO)*foot.affine_inverse()

func _show_weight() -> void:
	if absf(_lean.x)+absf(_give.x)+(absf(_lean.y)+absf(_give.y))*0.02<0.0005 and _shown_still:
		return
	_shown_still = absf(_lean.x)+absf(_give.x)<0.0005
	var pose := weight_transform()
	for child: Sprite2D in _painted:
		if is_instance_valid(child):
			child.transform = pose*(_painted[child] as Transform2D)
	queue_redraw()
var _shown_still := false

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
		_trail.clear()
		reset_physics_interpolation()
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
	draw_set_transform_matrix(weight_transform())
	draw_texture_rect(image,rect,false,Color.WHITE.lerp(Color(1.12,1.06,1.16),light))
	draw_set_transform_matrix(Transform2D.IDENTITY)
