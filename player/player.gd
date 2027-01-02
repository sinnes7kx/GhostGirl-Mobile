class_name Player
extends CharacterBody2D
## Ghost Girl: walk, floaty jump, Rose Hook (swing on rings, pull light objects), carry and throw.
## Builds its own children so the room scene stays a plain list of nodes.

signal faded  ## fell into a pit; the room respawns her
signal moon_spell_cast(origin: Vector2, direction: int)

const AnimationAtlases = preload("res://player/animation_atlases.gd")
const MoonOrbEffect = preload("res://player/moon_orb_effect.gd")
const HookAction = preload("res://player/hook_action_animation.gd")
var _hook_action := HookAction.new()
const HookSwing = preload("res://player/hook_swing_animation.gd")
var _hook_swing := HookSwing.new()
const AirAnimation = preload("res://player/air_animation.gd")
var _air := AirAnimation.new()
var _hook_windup := 0.0
const ObjectAnimation = preload("res://player/object_animation.gd")
enum ObjectPhase { NONE, PICKUP, DROP, THROW }
var _object_phase := ObjectPhase.NONE
var _object_time := 0.0
var _object_facing := 1
var _object_start := Vector2.ZERO
var _object_released := false
var _throw_tail := -1.0        ## finishing the throw while she stands still
var _idle_time := 0.0
var _strolling := false
const HeldHook = preload("res://player/held_hook.gd")
var _held_hook: HeldHook

@export var conjuration_enabled := false
@export_range(0.1,10.0,0.1) var conjuration_hold_seconds := 3.0
@export_range(1.0,60.0,0.5) var conjuration_released_seconds := 12.0
const CONJURED_STONE := preload("res://props/conjured_moonstone.gd")
var _conjured_stone: RigidBody2D
var _mouse_spell_pending := 0
@export var spell_enabled := true  ## Prototype access; individual rooms may lock this ability.
var _casting := false
const HOOK_COOLDOWN := 0.22
var _hook_cooldown := 0.0
var _foot_distance := 0.0
var _gait_phase := 0.0
var _ground_travel := 0.0
var _contact_speed := 0.0
var _foot_side := false
var _cast_released := false
var _cast_facing := 1
var _moon_arc: MoonArc

const SPEED := 260.0
const ACCEL := 2200.0
const JUMP_VELOCITY := -560.0
const GRAVITY_UP := 1200.0
const GRAVITY_DOWN := 1600.0
const HOOK_RANGE := 400.0
const HOOK_SPEED := 1800.0
const PULL_SPEED := 900.0
const SWING_PUMP := 900.0
const RELEASE_BOOST := -260.0
const PICKUP_RANGE := 80.0
const THROW_VELOCITY := Vector2(460.0, -520.0)
const HOLD_TO_SET_DOWN := 0.35
const HAND_OFFSET := Vector2(14, -40)
const CARRY_OFFSET := Vector2(0, -96)

enum Hook { IDLE, FLYING, SWINGING, PULLING, WINDUP }

var facing := 1
var hook_state := Hook.IDLE
var hook_target: Node2D = null
var hook_tip := Vector2.ZERO           ## global position of the rose head
var rope_length := 0.0
var rope_target_length := 0.0
var carried: Crate = null
var candidate: Node2D = null          ## the glowing aim-selected target
const PAD_AIM_CONE := 52.0
var spawn_point := Vector2.ZERO
var _hand_down_time := -1.0
var _sprite: AnimatedSprite2D
var _fading := false
var _cam: Camera2D
var _swing_time := 0.0
var _released_frame := -1

# Presentation only: bounded world-space trail and one short burst per confirmed latch.
const HOOK_TRAIL_LIMIT := 6
const HOOK_IMPACT_DURATION := 0.32
var _hook_trail: Array[Vector2] = []
var _hook_impact_origin := Vector2.ZERO
var _hook_impact_direction := Vector2.RIGHT
var _hook_impact_left := 0.0
var _hook_fx_clock := 0.0
const SparkBurst = preload("res://effects/spark_burst.gd")
const EternalStrike = preload("res://effects/eternal_strike.gd")
const HookChain = preload("res://effects/hook_chain.gd")
var _own_chain: HookChain   ## of an Eternal hook
## Physics ticks everything about her stands still when the hook bites: the moment the
## clash is read. A press during it is never lost; it simply ends the hold.
const LATCH_HOLD := 4
const PULL_HOLD := 2
var _hold := 0
var _hold_length := 1
var _zoom_punch := 0.0
var _zoom_base := Vector2.ONE
const HookAudio = preload("res://player/hook_audio.gd")
var _hook_audio: HookAudio
var _chain_tick := 0.0

# Responsiveness and juice state (presentation never feeds back into physics).
var _coyote_left := 0.0
var _jump_buffer_left := 0.0
var _hook_buffer_left := 0.0
var _hand_buffer_left := 0.0
var _jumped_since_ground := false
var _squash := Vector2.ONE
var _cam_kick_offset := Vector2.ZERO
var _cam_lead := 0.0
var _visuals: Node2D



@export_group("Movement")
@export var walk_speed := SPEED
@export var walk_acceleration := ACCEL
@export var jump_velocity := JUMP_VELOCITY
@export var rise_gravity := GRAVITY_UP
@export var fall_gravity := GRAVITY_DOWN

@export_group("Rose Hook")
@export var hook_range := HOOK_RANGE
@export var hook_flight_speed := HOOK_SPEED
@export var hook_pull_speed := PULL_SPEED
@export var swing_strength := SWING_PUMP
@export var release_boost := RELEASE_BOOST
@export var hook_cooldown := HOOK_COOLDOWN
@export var touch_aim_cone := PAD_AIM_CONE

@export_group("Object Handling")
@export var pickup_range := PICKUP_RANGE
@export var throw_impulse := THROW_VELOCITY
@export_range(0.5,2.0,0.05) var airborne_throw_multiplier := 1.0
@export var hold_to_drop := HOLD_TO_SET_DOWN

@export_group("Moon Spell")
@export_range(1.0,2000.0,1.0) var spell_range := 720.0
@export_range(1.0,6000.0,1.0) var spell_speed := 800.0
@export_range(1.0,100.0,1.0) var spell_hit_radius := 25.0
@export var directional_spell_aim := true
## Half-angle of the gentle aim assist towards receivers ahead of her.
@export_range(10.0,75.0,1.0) var spell_aim_cone := 35.0
@export var spell_color := Color("c6afff")
@export_range(0.1,0.6,0.01) var spell_trail_seconds := 0.26
@export_range(0.25,2.0,0.05) var spell_effect_scale := 1.0
@export_range(0.0,1.0,0.05) var spell_glow_strength := 0.85
@export_group("Presentation")
@export var visual_scale := Vector2.ONE
## Distance travelled during one full running cycle (two steps), matched to her feet.
@export_range(80.0,240.0,1.0) var walk_cycle_distance := 160.0
## The same for her princess walk, used while the stick is only tilted.
@export_range(40.0,160.0,1.0) var stroll_cycle_distance := 82.8
## Below this speed she walks instead of running.
@export_range(0.0,260.0,1.0) var stroll_speed := 150.0
## Standing around for this long makes her check her nails.
@export_range(2.0,60.0,0.5) var nail_check_after := 7.0
@export_range(-40.0,12.0,0.5) var effects_gain_db := 0.0
@export_range(-40.0,12.0,0.5) var hook_gain_db := 0.0
@export var show_feedback_particles := true
@export var camera_follow_offset := Vector2(0,-90)
@export_range(0.1,30.0,0.1) var camera_smoothing := 6.0

@export_group("Responsiveness")
## Grace period after walking off a ledge during which a jump still counts.
@export_range(0.0,0.25,0.01) var coyote_time := 0.10
## A jump pressed this long before landing fires on touchdown.
@export_range(0.0,0.25,0.01) var jump_buffer_time := 0.12
## Hook and hand presses made slightly early (cooldown, landing, finishing a
## throw) are remembered for this long instead of being dropped.
@export_range(0.0,0.3,0.01) var action_buffer_time := 0.14
## Ground braking when no direction is held, and when reversing direction.
@export var ground_deceleration := 3400.0
@export var turn_acceleration := 4200.0
## Gravity multiplier near the top of a held jump; a brief, readable hang.
@export_range(0.3,1.0,0.05) var apex_gravity_scale := 0.62
@export_range(0.0,240.0,1.0) var apex_speed_window := 110.0

@export_group("Juice")
## Squash-and-stretch on take-off, landing, latch and throw (visual only).
@export_range(0.0,0.4,0.01) var squash_strength := 0.16
@export_range(1.0,40.0,0.5) var squash_recovery := 16.0
## Brief camera nudge in the direction of an impact (pixels).
@export_range(0.0,16.0,0.5) var camera_kick := 6.0
## Camera leads slightly in the facing/moving direction.
@export_range(0.0,160.0,1.0) var camera_lookahead := 56.0
## Pit retry: fade out, reform at the spawn. Short keeps retries snappy.
@export_range(0.05,1.0,0.01) var respawn_fade_out := 0.24
@export_range(0.05,1.0,0.01) var respawn_fade_in := 0.30

func _ready() -> void:
	spawn_point = global_position
	_hook_audio = HookAudio.new()
	_hook_audio.gain_db = hook_gain_db
	add_child(_hook_audio)
	var feedback := GameplayFeedback.new()
	feedback.name = "GameplayFeedback"
	feedback.gain_db = effects_gain_db
	feedback.particles_enabled = show_feedback_particles
	add_child(feedback)
	collision_layer = 2
	# Masonry, bars, an echo's shoulders and roads of light.
	collision_mask = 1 | 8 | 16 | 64
	floor_snap_length = 6.0
	var shape := get_node_or_null("CollisionShape2D") as CollisionShape2D
	if shape==null:
		shape = CollisionShape2D.new()
		var capsule := CapsuleShape2D.new()
		capsule.radius = 16
		capsule.height = 80
		shape.shape = capsule
		shape.position = Vector2(0,-40)
		add_child(shape)

	var visuals := get_node_or_null("Visuals") as Node2D
	if visuals==null:
		visuals = Node2D.new()
		visuals.name = "Visuals"
		add_child(visuals)
	visuals.scale = visual_scale
	_visuals = visuals
	_sprite =visuals.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if _sprite==null:
		_sprite = AnimatedSprite2D.new()
		visuals.add_child(_sprite)
	if _sprite.sprite_frames==null:
		_sprite.sprite_frames = _build_frames()
	_held_hook = _sprite.get_node_or_null("HeldHook") as HeldHook
	if _held_hook==null:
		_held_hook = HeldHook.new()
		_held_hook.name = "HeldHook"
		_sprite.add_child(_held_hook)
	_sprite.frame_changed.connect(_on_spell_frame_changed)
	_sprite.animation_finished.connect(_on_spell_animation_finished)
	AnimationAtlases.select(_sprite, "hook_idle", facing)
	GroundShadow.under(self, 76.0, 0.0, _sprite)

	var cam := get_node_or_null("Camera2D") as Camera2D
	if cam==null:
		cam = Camera2D.new()
		add_child(cam)
	_cam = cam
	cam.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS  # drawn in between ticks like everything else
	cam.position_smoothing_enabled = true
	cam.position_smoothing_speed = camera_smoothing
	cam.position = camera_follow_offset  # not offset: Camera2D limits ignore offset
	cam.make_current()

	_moon_arc = MoonArc.new()
	_moon_arc.sprite = _sprite
	add_child(_moon_arc)
	move_child(_moon_arc, _visuals.get_index())  # behind her, so it never crosses her face

	Cosmetics.equipped_changed.connect(func(_slot: String) -> void: _apply_look())
	_apply_look()


var _camera_art_bounds := Rect2i()
var _camera_requested_zoom := 1.0

func _fit_camera_to_art() -> void:
	if not is_instance_valid(_cam) or not _camera_art_bounds.has_area():
		return
	var viewport_size := get_viewport_rect().size
	var minimum := maxf(viewport_size.x/float(_camera_art_bounds.size.x),viewport_size.y/float(_camera_art_bounds.size.y))
	_zoom_base = Vector2.ONE * maxf(_camera_requested_zoom,minimum)
	_cam.zoom = _zoom_base
	_cam.reset_smoothing()

func set_camera_limits(rect: Rect2i, zoom_factor: float = 1.0) -> void:
	var cam := _cam
	_camera_art_bounds = rect
	_camera_requested_zoom = zoom_factor
	if not get_viewport().size_changed.is_connected(_fit_camera_to_art):
		get_viewport().size_changed.connect(_fit_camera_to_art)
	_fit_camera_to_art()
	cam.limit_left = rect.position.x
	cam.limit_top = rect.position.y
	cam.limit_right = rect.end.x
	cam.limit_bottom = rect.end.y
	cam.reset_smoothing()


func _build_frames() -> SpriteFrames:
	return AnimationAtlases.build()


func _apply_look() -> void:
	if _sprite:
		var clothes: Dictionary = Cosmetics.clothes_for(Cosmetics.equipped_look())
		AnimationAtlases.prepare(clothes)
		AnimationAtlases.wear(_sprite,clothes)
	if _held_hook:
		_held_hook.set_hook(Cosmetics.hook_appearance())
	var accessories := get_node_or_null("CosmeticAccessories")
	if accessories==null:
		accessories = preload("res://effects/cosmetic_accessories.gd").new()
		accessories.name = "CosmeticAccessories"
		add_child(accessories)
	accessories.bind_sprite(_sprite)
	accessories.set_look(Cosmetics.worn_instance("headpiece"),Cosmetics.worn_instance("companion"),Cosmetics.worn_instance("wings"),Cosmetics.worn_instance("trail"))


# ---------------------------------------------------------------------------- per frame

## The room is over but she is still in the air: she finishes her leap, listening to nothing.
var coasting := false

func _physics_process(delta: float) -> void:
	var accessories := get_node_or_null("CosmeticAccessories")
	if accessories!=null:
		accessories.facing = facing
		accessories.set_motion(velocity,is_on_floor())
	if _fading:
		return
	if _hold > 0 and _hold_still(delta):
		return
	if coasting:
		_jump_buffer_left = 0.0
		_walk(delta,0.0)
		_squash = _squash.lerp(Vector2.ONE,1.0-exp(-squash_recovery*delta))
		if is_instance_valid(_visuals):
			_visuals.scale = visual_scale*_squash
		return
	_ground_travel = 0.0
	_contact_speed = 0.0
	_hook_cooldown = maxf(0.0,_hook_cooldown-delta)
	_tick_input_buffers(delta)
	if not is_instance_valid(carried):
		carried = null
	var axis := Input.get_axis("move_left", "move_right")
	if _casting and (absf(axis) > 0.1 or not is_on_floor() or Input.is_action_just_pressed("jump") or Input.is_action_just_pressed("hook") or Input.is_action_just_pressed("hand")):
		_casting = false
	if absf(axis) > 0.1 and _object_phase == ObjectPhase.NONE:
		facing = signi(int(signf(axis)))

	if hook_state != Hook.IDLE and not is_instance_valid(hook_target):
		release_hook(false)
	match hook_state:
		Hook.SWINGING:
			_catapult_active = false
			_swing(delta, axis)
		_:
			_walk(delta, axis)

	_hook_impact_left = maxf(0.0, _hook_impact_left - delta)
	_hook_fx_clock = fmod(_hook_fx_clock + delta, 8.0)
	_update_hook(delta)
	_hook_audio.rustle(_chain_stir(),(hook_tip+hand_position())*0.5,delta)
	_update_hook_trail()
	_chain_tick = maxf(0.0, _chain_tick - delta)
	if hook_state == Hook.PULLING and _chain_tick <= 0.0:
		_hook_audio.cue("tension", hook_tip)
		_chain_tick = 0.38
	_update_object_action(delta)
	_update_hand()
	_update_candidate()
	if Input.is_action_just_pressed("spell") or _mouse_spell_pending == 1:
		start_spell_cast()
	elif _mouse_spell_pending == 2 or Input.is_action_just_pressed("conjure"):
		try_conjure_moonstone()
	_mouse_spell_pending = 0
	_air.update(delta,is_on_floor(),hook_state!=Hook.IDLE or carried!=null or _object_phase!=ObjectPhase.NONE or _casting,_contact_speed,velocity.x)
	_animate(axis, delta)
	_update_carried_object()
	_update_juice(delta)
	queue_redraw()


## True while the hold lasts. Sparks, sound and camera go on; she trembles and stays.
func _hold_still(delta: float) -> bool:
	_hold -= 1
	var pressed := Input.is_action_just_pressed("jump") or Input.is_action_just_pressed("hook") or Input.is_action_just_pressed("hand")
	if _hold <= 0 or pressed or hook_state not in [Hook.SWINGING, Hook.PULLING]:
		_hold = 0
		_visuals.position = Vector2.ZERO
		return false
	var shake := float(_hold) / float(_hold_length)
	_visuals.position = _hook_impact_direction.orthogonal() * (2.6 if _hold % 2 == 0 else -2.6) * shake
	_hook_impact_left = maxf(0.0, _hook_impact_left - delta)
	_update_juice(delta)
	queue_redraw()
	return true


func _clash(ticks: int, strength: float) -> void:
	_hold = ticks
	_hold_length = maxi(1, ticks)
	_zoom_punch = 0.028 * strength
	if show_feedback_particles:
		var hook: Dictionary = Cosmetics.hook_appearance()
		if not hook.get("strike", {}).is_empty():
			EternalStrike.strike(self, hook_tip, _hook_impact_direction, hook.strike, hook.get("head_tint", Color.WHITE), strength)
			return
		SparkBurst.strike(self, hook_tip, _hook_impact_direction, (hook.chain as Color).lerp(Color("ffc27a"), 0.6), strength)


## Remember early presses briefly so a tap made a few frames before it becomes
## legal (landing, cooldown, end of a throw) still happens.
func _tick_input_buffers(delta: float) -> void:
	_jump_buffer_left = maxf(0.0,_jump_buffer_left-delta)
	_hook_buffer_left = maxf(0.0,_hook_buffer_left-delta)
	_hand_buffer_left = maxf(0.0,_hand_buffer_left-delta)
	if Input.is_action_just_pressed("jump"):
		_jump_buffer_left = jump_buffer_time
	if Input.is_action_just_pressed("hook") and carried == null:
		_hook_buffer_left = action_buffer_time
	# Only presses made while a pickup/throw animation is still committing are
	# kept; a press during a hook pull keeps its old meaning (none).
	if Input.is_action_just_pressed("hand") and _object_phase != ObjectPhase.NONE:
		_hand_buffer_left = action_buffer_time


## Visual-only squash, camera kick and look-ahead. Never alters collision.
func _update_juice(delta: float) -> void:
	var blend := 1.0-exp(-squash_recovery*delta)
	_squash = _squash.lerp(Vector2.ONE,blend)
	if is_instance_valid(_visuals):
		_visuals.scale = visual_scale*_squash
	if is_instance_valid(_cam):
		_cam_kick_offset = _cam_kick_offset.lerp(Vector2.ZERO,1.0-exp(-14.0*delta))
		var moving := absf(velocity.x)>40.0
		var lead_target := float(facing)*camera_lookahead*(1.0 if moving else 0.45)
		_cam_lead = lerpf(_cam_lead,lead_target,1.0-exp(-2.2*delta))
		_cam.position = camera_follow_offset+Vector2(_cam_lead,0.0)
		_cam.offset = _cam_kick_offset
		_zoom_punch = lerpf(_zoom_punch,0.0,1.0-exp(-11.0*delta))
		_cam.zoom = _zoom_base*(1.0+(_zoom_punch if _zoom_punch>0.0004 else 0.0))


## Stretch along +y for >1, squash for <1; width compensates to keep volume.
func punch_squash(vertical: float) -> void:
	if squash_strength<=0.0:
		return
	var amount := clampf(vertical,-1.0,1.0)*squash_strength
	_squash = Vector2(1.0-amount*0.7,1.0+amount)


func kick_camera(direction: Vector2, strength: float = 1.0) -> void:
	if camera_kick<=0.0:
		return
	_cam_kick_offset += direction.normalized()*camera_kick*clampf(strength,0.0,1.5)
	_cam_kick_offset = _cam_kick_offset.limit_length(camera_kick*1.5)


var _catapult_active := false
var _catapult_steering := 0.0
var _catapult_lateral_speed := 0.0

## Launch through the ordinary swept character movement, never teleport.
func launch_from_catapult(impulse: Vector2, steering: float = 0.0) -> bool:
	if not is_on_floor() or _fading or hook_state != Hook.IDLE or carried != null or _object_phase != ObjectPhase.NONE:
		return false
	_catapult_active = true
	_catapult_steering = steering
	_catapult_lateral_speed = absf(impulse.x)
	velocity = impulse
	_casting = false
	return true

## Leave a looking-glass (or a memory) at `at` with the given velocity. Fast
## sideways exits stay ballistic, so a long fall becomes a long flight.
func pass_through_glass(
	at: Vector2,
	out: Vector2,
	steering: float
) -> void:
	if hook_state != Hook.IDLE:
		release_hook(false)

	# Cancel temporary movement and casting states.
	_casting = false
	_cast_released = false

	# Release any active object action safely.
	if _object_phase != ObjectPhase.NONE:
		_cancel_object_action()

	# Move to the destination and reset interpolation.
	global_position = at
	reset_physics_interpolation()

	# Apply the transformed outgoing velocity.
	velocity = out

	# Reset ground-contact and jump state.
	_contact_speed = 0.0
	_coyote_left = 0.0
	_jump_buffer_left = 0.0
	_jumped_since_ground = false

	# Preserve fast horizontal portal momentum.
	_catapult_active = absf(out.x) > walk_speed + 1.0
	_catapult_steering = steering
	_catapult_lateral_speed = absf(out.x)

	# Update facing based on the outgoing horizontal direction.
	if absf(out.x) > 1.0:
		facing = 1 if out.x > 0.0 else -1

	# Reset visual interpolation artifacts.
	_squash = Vector2.ONE

	if is_instance_valid(_visuals):
		_visuals.position = Vector2.ZERO
		_visuals.scale = visual_scale

## Let go of a held object without throwing it.
func drop_keepsake() -> void:
	if carried == null:
		return
	var crate := carried
	carried = null
	_cancel_object_action()
	crate.set_carried(false)

func cancel_cast() -> void:
	_casting = false

func _walk(delta: float, axis: float) -> void:
	var was_grounded := is_on_floor()
	if was_grounded:
		_coyote_left = coyote_time
		_jumped_since_ground = false
	else:
		_coyote_left = maxf(0.0,_coyote_left-delta)
	var g := rise_gravity if velocity.y < 0.0 else fall_gravity
	# Slightly floatier apex while the jump is held: easier to aim, still snappy.
	if not was_grounded and not _catapult_active and _jumped_since_ground and Input.is_action_pressed("jump") and absf(velocity.y) < apex_speed_window:
		g *= apex_gravity_scale
	velocity.y = minf(velocity.y + g * delta, 1400.0)
	if not _catapult_active:
		var target := axis * walk_speed
		var rate := walk_acceleration
		if was_grounded:
			if absf(axis) < 0.1:
				rate = ground_deceleration
			elif absf(velocity.x) > 10.0 and signf(target) != signf(velocity.x):
				rate = turn_acceleration
		velocity.x = move_toward(velocity.x, target, rate * delta)
		if _jump_buffer_left > 0.0 and _coyote_left > 0.0 and not _jumped_since_ground:
			velocity.y = jump_velocity
			_jump_buffer_left = 0.0
			_coyote_left = 0.0
			_jumped_since_ground = true
			punch_squash(0.85)
			GameplayFeedback.play_at(self,"jump",global_position,0.8)
			if not Input.is_action_pressed("jump"):
				velocity.y *= 0.55  # buffered tap already released: short hop
		elif Input.is_action_just_released("jump") and velocity.y < -200.0:
			velocity.y *= 0.55  # short hop on tap, full hop on hold
	elif _catapult_steering > 0.0 and absf(axis) > 0.1:
		velocity.x = move_toward(velocity.x, axis * _catapult_lateral_speed, _catapult_steering * delta)
	var fall_speed := velocity.y
	_contact_speed = maxf(0.0,fall_speed)
	var before_x := global_position.x
	move_and_slide()
	if _catapult_active and (is_on_floor() or is_on_wall() or is_on_ceiling()):
		_catapult_active = false
	if was_grounded and is_on_floor():
		_ground_travel = absf(global_position.x-before_x)
	if is_on_floor() and _ground_travel>0.05 and absf(velocity.x)>30.0:
		# Only a gently tilted stick is a stroll; she never slows down to start a run.
		_strolling = absf(axis)*walk_speed<stroll_speed and absf(axis)>0.1
		var stride := maxf(1.0,stroll_cycle_distance if _strolling else walk_cycle_distance)
		_gait_phase = fposmod(_gait_phase+_ground_travel/stride,1.0)
		_foot_distance += _ground_travel
		if _foot_distance>=stride*0.5:
			_foot_distance = fmod(_foot_distance,stride*0.5)
			_foot_side = not _foot_side
			GameplayFeedback.play_at(self,"step_a" if _foot_side else "step_b",global_position,0.65,false)
	else:
		_foot_distance = 0.0
		_gait_phase = 0.0
	if not was_grounded and is_on_floor() and fall_speed>190.0:
		var impact := clampf(fall_speed/650.0,0.35,1.0)
		GameplayFeedback.play_at(self,"land",global_position,impact)
		punch_squash(-impact)
		if fall_speed>520.0:
			kick_camera(Vector2.DOWN,impact)


## The chain creaks where she turns and the air sings where she is fastest.
var _swing_side := 0.0
var _swing_way := 0.0
func _hear_swing(from_anchor: Vector2) -> void:
	var side := signf(from_anchor.x)
	if side != _swing_side and _swing_side != 0.0 and velocity.length() > 170.0:
		GameplayFeedback.play_at(self,"swing",global_position+Vector2(0,-45),clampf(velocity.length()/620.0,0.25,1.0),false)
	_swing_side = side
	var way := signf(velocity.x) if absf(velocity.x) > 12.0 else _swing_way
	if way != _swing_way and _swing_way != 0.0 and absf(from_anchor.x) > 40.0:
		GameplayFeedback.play_at(self,"creak",hook_tip,1.0,false)
	_swing_way = way


## Pendulum: gravity plus a rope constraint that removes outward velocity.
func _swing(delta: float, axis: float) -> void:
	var anchor := hook_target.global_position
	rope_length = move_toward(rope_length, rope_target_length, 500.0 * delta)
	velocity.y += fall_gravity * 0.8 * delta
	var to_player := global_position + Vector2(0, -40) - anchor
	_swing_time += delta
	_hear_swing(to_player)
	velocity.x += axis * swing_strength * 0.5 * delta
	move_and_slide()
	to_player = global_position + Vector2(0, -40) - anchor
	if to_player.length() > rope_length:
		var dir := to_player.normalized()
		global_position = anchor + dir * rope_length - Vector2(0, -40)
		var radial := velocity.dot(dir)
		if radial > 0.0:
			velocity -= dir * radial
	if Input.is_action_just_pressed("jump") or Input.is_action_just_pressed("hook") or (is_on_floor() and _swing_time > 0.3):
		# The press is spent on letting go; never replay it as a jump/re-hook.
		_jump_buffer_left = 0.0
		_hook_buffer_left = 0.0
		release_hook(not is_on_floor())


# ---------------------------------------------------------------------------- Rose Hook

## Desktop hook is always assisted. A deliberately tilted mobile movement
## pad remains available for choosing an alternate anchor.
func _aim_direction() -> Vector2:
	if Controls.hook_pad_active:
		return Controls.hook_pad_aim
	return Vector2.ZERO

func _select_hook_target(aim: Vector2,cone_degrees: float) -> Node2D:
	var best: Node2D = null
	var best_score := INF
	var origin := hand_position()
	var directed := not aim.is_zero_approx()
	var min_dot := cos(deg_to_rad(cone_degrees))
	for node in get_tree().get_nodes_in_group("hook_target"):
		var target := node as Node2D
		if not is_instance_valid(target) or not target.is_visible_in_tree() or target.get_parent()!=get_parent():
			continue
		var offset := target.global_position-origin
		var distance := offset.length()
		if distance>hook_range or distance<1.0 or not _clear_line(origin,target):
			continue
		var score: float
		if directed:
			var alignment := aim.normalized().dot(offset/distance)
			if alignment<min_dot:
				continue
			# Angular accuracy dominates distance; slight assist makes touch
			# aiming forgiving without snapping to a target behind the player.
			score = acos(clampf(alignment,-1.0,1.0))*600.0+distance*0.22
		else:
			score = distance+(0.0 if signf(offset.x)==facing or absf(offset.x)<24.0 else 400.0)
		if score<best_score:
			best_score = score
			best = target
	return best

## Resolve the current aim before firing. Windup and flight keep that target,
## regardless of later input or movement.
func _update_candidate() -> void:
	var best: Node2D = null
	if hook_state == Hook.IDLE and carried == null:
		best = _select_hook_target(_aim_direction(),touch_aim_cone)
	if best != candidate:
		if is_instance_valid(candidate):
			candidate.set("highlighted", false)
		candidate = best
		if candidate:
			candidate.set("highlighted", true)
	if _released_frame == Engine.get_physics_frames():
		_hook_buffer_left = 0.0
	elif _hook_buffer_left > 0.0 and hook_state == Hook.IDLE and is_instance_valid(candidate):
		if fire_hook():
			_hook_buffer_left = 0.0


func fire_hook() -> bool:
	if _hook_cooldown>0.0 or not is_instance_valid(candidate) or carried != null or hook_state != Hook.IDLE or _fading or _object_phase != ObjectPhase.NONE:
		return false
	_casting = false
	hook_target = candidate
	facing = 1 if hook_target.global_position.x >= global_position.x else -1
	hook_tip = hand_position()
	hook_state = Hook.WINDUP
	_hook_windup = 0.0
	_air.release_time = AirAnimation.RELEASE_DURATION
	_hook_action.begin(facing,not is_on_floor())
	_hook_audio.cue("windup", hand_position())
	return true


## How hard the chain is moving, 0..1.
func _chain_stir() -> float:
	match hook_state:
		Hook.SWINGING:
			return 0.0 if _hold > 0 else clampf((velocity.length() - 40.0) / 560.0, 0.0, 1.0)
		Hook.PULLING, Hook.FLYING:
			return 0.75
	return 0.0


func _update_hook(delta: float) -> void:
	match hook_state:
		Hook.WINDUP:
			if not is_instance_valid(hook_target) or not hook_target.is_visible_in_tree():
				release_hook(false)
				return
			facing = 1 if hook_target.global_position.x >= global_position.x else -1
			_hook_windup += delta
			var swung: float = _hook_action.swing_time(_hook_windup)
			if swung >= 0.0:
				_moon_arc.follow(_hook_action.clip, swung, facing)
			if _hook_windup >= HookAction.WINDUP:
				if hand_position().distance_to(hook_target.global_position) > hook_range or not _clear_line(hand_position(), hook_target):
					release_hook(false)
					return
				hook_tip = hand_position()
				_hook_trail.clear()
				hook_state = Hook.FLYING
				_hook_audio.cue("launch", hook_tip)
				_moon_arc.follow(_hook_action.clip, HookAction.LAUNCH[_hook_action.clip], facing)
		Hook.FLYING:
			if not is_instance_valid(hook_target):
				release_hook(false)
				return
			var previous_tip := hook_tip
			hook_tip = hook_tip.move_toward(hook_target.global_position, hook_flight_speed * delta)
			if hook_tip.distance_to(hook_target.global_position) < 2.0:
				_hook_impact_origin = hook_tip
				_hook_impact_direction = (hook_tip - previous_tip).normalized()
				if _hook_impact_direction.is_zero_approx():
					_hook_impact_direction = Vector2(float(facing), 0.0)
				_hook_impact_left = HOOK_IMPACT_DURATION
				_hook_audio.cue("pull" if hook_target is Crate else "latch", hook_tip)
				GameplayFeedback.play_at(self,"chain",(hook_tip+hand_position())*0.5,1.0,false)
				_chain_tick = 0.32
				# Latch reads as a physical catch: small tug toward the anchor.
				punch_squash(0.45)
				kick_camera(hook_tip - hand_position(), 1.2)
				_clash(PULL_HOLD if hook_target is Crate else LATCH_HOLD, 0.6 if hook_target is Crate else 1.0)
				if hook_target.has_method("struck"):
					hook_target.call("struck", _hook_impact_direction)
				if hook_target is Crate:
					hook_state = Hook.PULLING
					(hook_target as Crate).start_pull()
				else:
					hook_state = Hook.SWINGING
					_swing_time = 0.0
					_swing_side = 0.0
					_swing_way = 0.0
					rope_length = (global_position + Vector2(0, -40)).distance_to(hook_target.global_position)
					rope_target_length = clampf(rope_length * 0.85, 160.0, 260.0)
		Hook.PULLING:
			var crate := hook_target as Crate
			var goal := global_position + _carry_rest_offset()
			crate.global_position = crate.global_position.move_toward(goal, hook_pull_speed * delta)
			hook_tip = crate.global_position
			if crate.global_position.distance_to(goal) < 8.0:
				_hook_cooldown = hook_cooldown
				hook_state = Hook.IDLE
				hook_target = null
				_hook_action.cancel()
				_hook_audio.cue("release", hand_position())
				pick_up(crate)
		Hook.SWINGING:
			hook_tip = hook_target.global_position


func release_hook(boost: bool) -> void:
	if hook_state == Hook.WINDUP:
		_moon_arc.stop()
	if hook_state != Hook.IDLE:
		_hook_cooldown = hook_cooldown
	if hook_state != Hook.IDLE and not _fading and is_instance_valid(_hook_audio):
		_hook_audio.cue("release", hand_position())
		GameplayFeedback.play_at(self,"chain",hand_position(),1.0,false)
	if hook_state == Hook.PULLING and is_instance_valid(hook_target):
		(hook_target as Crate).stop_pull()
	if hook_state == Hook.SWINGING and boost:
		velocity.y += release_boost
		punch_squash(0.7)
		if not _fading:
			_air.begin_release(_hook_swing.direction if _hook_swing.active else facing)
			_hook_action.cancel()
	_released_frame = Engine.get_physics_frames()
	hook_state = Hook.IDLE
	hook_target = null
	queue_redraw()


func hand_position() -> Vector2:
	return global_position + Vector2(HAND_OFFSET.x * facing, HAND_OFFSET.y)


## Visible if the centre or any edge midpoint of the target can be seen (crates peek over ledges).
func _clear_line(from: Vector2, target: Node2D) -> bool:
	var space := get_world_2d().direct_space_state
	for edge: Vector2 in [Vector2.ZERO, Vector2(-20, 0), Vector2(20, 0), Vector2(0, -20)]:
		var query := PhysicsRayQueryParameters2D.create(from, target.global_position + edge, 9 if target is Crate else 1)
		query.exclude = [get_rid()]
		if target is CollisionObject2D:
			query.exclude.append((target as CollisionObject2D).get_rid())
		if space.intersect_ray(query).is_empty():
			return true
	return false


# ---------------------------------------------------------------------------- carry and throw

## A canceled touch is not a deliberate tap-to-throw. Keep any carried
## object and already committed animation intact.
func cancel_hand_gesture() -> void:
	_hand_down_time = -1.0

func _update_hand() -> void:
	if hook_state != Hook.IDLE or _object_phase != ObjectPhase.NONE:
		return
	var buffered := _hand_buffer_left > 0.0 and not Input.is_action_just_pressed("hand")
	if Input.is_action_just_pressed("hand") or buffered:
		_hand_buffer_left = 0.0
		_hand_down_time = 0.0
		if carried == null:
			var crate := _nearest_crate()
			if crate:
				_begin_pickup(crate)
				_hand_down_time = -1.0  # this press was the pick-up
		elif buffered and not Input.is_action_pressed("hand"):
			# A tap made during the pickup animation throws as soon as it can.
			_begin_release(ObjectPhase.THROW)
			_hand_down_time = -1.0
	elif _hand_down_time >= 0.0 and Input.is_action_pressed("hand"):
		_hand_down_time += get_physics_process_delta_time()
		if _hand_down_time >= hold_to_drop and carried:
			_begin_release(ObjectPhase.DROP)
			_hand_down_time = -1.0
	elif _hand_down_time >= 0.0 and not Input.is_action_pressed("hand"):
		if carried:
			_begin_release(ObjectPhase.THROW)
		_hand_down_time = -1.0


func _nearest_crate() -> Crate:
	var best: Crate = null
	for node in get_tree().get_nodes_in_group("carryable"):
		var crate := node as Crate
		var d := crate.global_position.distance_to(global_position + Vector2(0, -30))
		if d < pickup_range and (best == null or d < best.global_position.distance_to(global_position)):
			best = crate
	return best


func _carry_rest_offset() -> Vector2:
	return ObjectAnimation.offset_for("object_rest", 0.0, facing) if ObjectAnimation.has_art(_sprite) else CARRY_OFFSET


func _begin_pickup(crate: Crate) -> void:
	if not is_instance_valid(crate) or carried != null:
		return
	facing = 1 if crate.global_position.x >= global_position.x else -1
	_object_start = crate.global_position
	pick_up(crate)
	if ObjectAnimation.has_art(_sprite):
		_begin_object_action(ObjectPhase.PICKUP)


func _begin_release(phase: ObjectPhase) -> void:
	if not is_instance_valid(carried):
		return
	if not ObjectAnimation.has_art(_sprite):
		if phase == ObjectPhase.THROW:
			throw()
		else:
			set_down()
		return
	_begin_object_action(phase)


func _begin_object_action(phase: ObjectPhase) -> void:
	_hook_action.cancel()
	_casting = false
	_object_phase = phase
	_object_time = 0.0
	_throw_tail = -1.0
	_object_facing = facing
	_object_released = false


func _cancel_object_action() -> void:
	_object_phase = ObjectPhase.NONE
	_object_time = 0.0
	_object_released = false
	_hand_down_time = -1.0
	_throw_tail = -1.0


func _update_object_action(delta: float) -> void:
	if _object_phase == ObjectPhase.NONE:
		return
	if not _object_released and not is_instance_valid(carried):
		carried = null
		_cancel_object_action()
		return
	_object_time += delta
	if not _object_released and _object_time >= ObjectAnimation.RELEASE:
		if _object_phase == ObjectPhase.THROW:
			_object_released = true
			throw()
		elif _object_phase == ObjectPhase.DROP:
			_object_released = true
			set_down()
	if _object_time >= ObjectAnimation.DURATION:
		var thrown := _object_phase == ObjectPhase.THROW
		var at := _object_time
		_cancel_object_action()
		_throw_tail = at if thrown else -1.0


func pick_up(crate: Crate) -> void:
	if not is_instance_valid(crate) or carried != null:
		return
	carried = crate
	crate.set_carried(true)
	GameplayFeedback.play_at(self,"pickup",crate.global_position,0.75)
	punch_squash(-0.3)


func throw() -> void:
	if carried == null:
		return
	var crate := carried
	carried = null
	crate.set_carried(false)
	var origin := throw_origin()
	var launch := throw_velocity()
	GameplayFeedback.play_at(self,"throw",origin,0.9)
	_moon_arc.follow("object_throw", ObjectAnimation.THROW_RELEASE, _object_facing if _object_phase == ObjectPhase.THROW else facing)
	punch_squash(-0.4)
	kick_camera(Vector2(float(facing), -0.3), 0.45)
	crate.global_position = origin
	PhysicsServer2D.body_set_state(crate.get_rid(), PhysicsServer2D.BODY_STATE_TRANSFORM, Transform2D(0.0, origin))
	crate.linear_velocity = launch
	PhysicsServer2D.body_set_state(crate.get_rid(), PhysicsServer2D.BODY_STATE_LINEAR_VELOCITY, launch)


func set_down() -> void:
	if carried == null:
		return
	var crate := carried
	carried = null
	crate.set_carried(false)
	var origin := global_position + Vector2(44 * facing, -24)
	GameplayFeedback.play_at(self,"land",origin,0.65)
	crate.global_position = origin
	PhysicsServer2D.body_set_state(crate.get_rid(), PhysicsServer2D.BODY_STATE_TRANSFORM, Transform2D(0.0, origin))
	crate.linear_velocity = Vector2.ZERO
	PhysicsServer2D.body_set_state(crate.get_rid(), PhysicsServer2D.BODY_STATE_LINEAR_VELOCITY, Vector2.ZERO)


func throw_origin() -> Vector2:
	if ObjectAnimation.has_art(_sprite):
		return global_position + ObjectAnimation.mirrored(ObjectAnimation.THROW_ORIGIN, facing)
	return global_position + CARRY_OFFSET + Vector2(10 * facing, 0)


func throw_velocity() -> Vector2:
	var boost := 1.0 if is_on_floor() else airborne_throw_multiplier
	return Vector2(throw_impulse.x * facing * boost + velocity.x * 0.4, throw_impulse.y)


func _update_carried_object() -> void:
	if carried == null:
		return
	if not ObjectAnimation.has_art(_sprite):
		carried.global_position = global_position + CARRY_OFFSET
		return
	var time := _object_time
	match _object_phase:
		ObjectPhase.PICKUP:
			var held := ObjectAnimation.offset_for("object_pickup", ObjectAnimation.pickup_time(time), _object_facing)
			var blend := smoothstep(0.0, 1.0, clampf((time - ObjectAnimation.GRAB) / 0.14, 0.0, 1.0))
			carried.global_position = _object_start.lerp(global_position + held, blend)
		ObjectPhase.DROP:
			var held := ObjectAnimation.offset_for("object_pickup", ObjectAnimation.drop_time(time), _object_facing)
			var blend := smoothstep(0.0, 1.0, clampf(time / ObjectAnimation.RELEASE, 0.0, 1.0))
			carried.global_position = global_position + held.lerp(ObjectAnimation.mirrored(ObjectAnimation.SET_DOWN, _object_facing), blend)
		ObjectPhase.THROW:
			# Leaves her hands exactly where the physics body will start.
			var held := ObjectAnimation.offset_for("object_throw", ObjectAnimation.throw_time(time), _object_facing)
			var blend := smoothstep(0.6, 1.0, clampf(time / ObjectAnimation.RELEASE, 0.0, 1.0))
			carried.global_position = global_position + held.lerp(ObjectAnimation.mirrored(ObjectAnimation.THROW_ORIGIN, _object_facing), blend)
		_:
			var walking := _is_walking()
			carried.global_position = global_position + (ObjectAnimation.offset_for("object_carry", _gait_phase * AnimationAtlases.length("object_carry"), facing) if walking else ObjectAnimation.offset_for("object_rest", _idle_time, facing))


func _is_walking() -> bool:
	return _ground_travel>0.05 and absf(velocity.x)>30.0 and is_on_floor()


# ---------------------------------------------------------------------------- visuals

func has_spell_animation() -> bool:
	return spell_enabled and is_instance_valid(_sprite) and _sprite.sprite_frames.has_animation("spell_cast_right") and _sprite.sprite_frames.has_animation("spell_cast_left")


## Her arms still follow through after this, but the next spell may already interrupt it.
const SPELL_RECAST := 0.66

func _cast_busy() -> bool:
	if not _casting:
		return false
	return AnimationAtlases.Sheets.CLIPS["spell_cast"].time[_sprite.frame] < SPELL_RECAST


func start_spell_cast() -> bool:
	if not has_spell_animation() or _fading or _cast_busy() or carried != null or hook_state != Hook.IDLE or _object_phase != ObjectPhase.NONE or not is_on_floor():
		return false
	_hook_action.cancel()
	_casting = true
	_cast_released = false
	_cast_facing = facing
	_sprite.rotation = 0.0
	_sprite.position = Vector2.ZERO
	AnimationAtlases.select(_sprite, "spell_cast", _cast_facing)
	# The orb leaves with the button press, so her arms are already on their way.
	_sprite.set_frame_and_progress(AnimationAtlases.frame_at("spell_cast", 0.08), 0.0)
	_release_moon_spell()
	return true


func _on_spell_frame_changed() -> void:
	# Legacy animation signal is retained, but release is input-driven.
	pass

## No cursor tracking. Prefer a straight shot at a receiver in front of her.
## A modest angular assist makes nearby elevated receivers easier to reach.
## The orb still travels, respects its range and must actually hit the receiver.
func _spell_aim(origin: Vector2) -> Vector2:
	if Controls.hook_pad_active and not Controls.hook_pad_aim.is_zero_approx():
		return Controls.hook_pad_aim.normalized()
	var forward := Vector2(float(_cast_facing),0.0)
	var best := forward
	var best_score := INF
	var space := get_world_2d().direct_space_state
	for node in get_tree().get_nodes_in_group("moon_orb_target"):
		var receiver := node as Node2D
		if not is_instance_valid(receiver) or receiver.get_parent()!=get_parent() or not receiver.is_visible_in_tree():
			continue
		if not receiver.has_method("can_receive_moonlight") or not bool(receiver.call("can_receive_moonlight")):
			continue
		var point := receiver.global_position
		if receiver.has_method("moonlight_target_position"):
			point = receiver.call("moonlight_target_position")
		var offset := point-origin
		var distance := offset.length()
		if distance<1.0 or distance>spell_range:
			continue
		var alignment := forward.dot(offset/distance)
		if alignment<cos(deg_to_rad(spell_aim_cone)):
			continue
		var ray := PhysicsRayQueryParameters2D.create(origin,point,1)
		ray.exclude = [get_rid()]
		if not space.intersect_ray(ray).is_empty():
			continue
		# Keep established horizontal puzzle shots ahead of angled assistance.
		var score := acos(clampf(alignment,-1.0,1.0))*900.0+distance
		if score<best_score:
			best_score = score
			best = offset/distance
	return best

func _release_moon_spell() -> void:
	if _cast_released:
		return
	_cast_released = true
	var origin := global_position + Vector2(30.0 * _cast_facing, -66.0)
	# A boarded lift/clock has a direct control; no stray projectile is
	# emitted when changing floors. Remote calls always require a hit.
	if get_parent().has_method("try_boarded_spell") and bool(get_parent().call("try_boarded_spell")):
		GameplayFeedback.play_at(self,"spell_launch",origin)
		return
	var orb := MoonOrbEffect.new()
	orb.direction = _cast_facing
	var aim := _spell_aim(origin) if directional_spell_aim else Vector2.ZERO
	orb.aim_axis = aim if not aim.is_zero_approx() else Vector2(float(_cast_facing),0.0)
	orb.flight_speed = spell_speed
	orb.travel_range = spell_range
	orb.hit_radius = spell_hit_radius
	var look := Cosmetics.spell_appearance()
	orb.moon_tint = spell_color if str(look.style).is_empty() else Color(look.tint)
	orb.cosmetic_style = str(look.style)
	orb.trail_seconds = spell_trail_seconds
	orb.effect_scale = spell_effect_scale
	orb.glow_strength = spell_glow_strength
	orb.z_index = 2
	get_parent().add_child(orb)
	orb.global_position = origin
	orb.reset_physics_interpolation()
	_moon_arc.follow("spell_cast", 0.08, _cast_facing, orb.moon_tint)
	kick_camera(Vector2(-_cast_facing,-0.2),0.35)
	GameplayFeedback.play_at(self,"spell_launch",origin,1.0,false)
	moon_spell_cast.emit(origin, _cast_facing)


func _on_spell_animation_finished() -> void:
	if _casting and String(_sprite.animation).begins_with("spell_cast_"):
		_casting = false
		_animate(0.0)


func _animate(_axis: float, delta: float = 0.0) -> void:
	if _casting and (carried != null or hook_state != Hook.IDLE):
		_casting = false
	if is_instance_valid(_held_hook):
		# Once thrown, the hook is drawn at the end of its chain instead.
		_held_hook.set_allowed(hook_state == Hook.IDLE or hook_state == Hook.WINDUP)
		if hook_state != Hook.WINDUP or not _hook_action.pushing:
			_held_hook.swing = NAN
	if _casting:
		_idle_time = 0.0
		return
	if hook_state == Hook.IDLE:
		if _object_phase != ObjectPhase.NONE:
			match _object_phase:
				ObjectPhase.THROW:
					if _object_time < ObjectAnimation.RELEASE:
						_moon_arc.follow("object_throw", ObjectAnimation.throw_time(_object_time), _object_facing)
					ObjectAnimation.pose(_sprite, "object_throw", ObjectAnimation.throw_time(_object_time), _object_facing)
				ObjectPhase.DROP:
					ObjectAnimation.pose(_sprite, "object_pickup", ObjectAnimation.drop_time(_object_time), _object_facing)
				_:
					ObjectAnimation.pose(_sprite, "object_pickup", ObjectAnimation.pickup_time(_object_time), _object_facing)
			_idle_time = 0.0
			return
		if carried != null:
			if _is_walking():
				_idle_time = 0.0
				ObjectAnimation.pose(_sprite, "object_carry", _gait_phase * AnimationAtlases.length("object_carry"), facing)
			else:
				_idle_time += delta
				ObjectAnimation.pose(_sprite, "object_rest", _idle_time, facing)
			return
	if hook_state == Hook.SWINGING and is_instance_valid(hook_target):
		if _hook_swing.present(_sprite, to_local(hook_target.global_position), velocity, _hook_action.direction, delta):
			_hook_action.direction = _hook_swing.direction
			_idle_time = 0.0
			return
	_hook_swing.reset()
	_sprite.position = Vector2.ZERO
	_sprite.rotation = 0.0
	if not _fading and hook_state == Hook.IDLE and _air.releasing() and _air.present(_sprite, velocity, facing):
		return
	var windup := hook_state == Hook.WINDUP
	var tethered := hook_state != Hook.IDLE and not windup
	var pose_direction := facing
	if is_instance_valid(hook_target) and (windup or tethered):
		var dx := hook_target.global_position.x - global_position.x
		pose_direction = _hook_action.direction if absf(dx) < 12.0 else (1 if dx > 0.0 else -1)
	var walking := _is_walking()
	if _hook_action.update(_sprite, windup, tethered, _hook_windup, pose_direction, delta, carried != null, walking or not is_on_floor()):
		if windup and _hook_action.pushing and is_instance_valid(_held_hook):
			_held_hook.slide = _hook_action.slide()
			_held_hook.swing = _hook_action.shaft()
		_idle_time = 0.0
		return
	# The end of a throw is only for show: anything else she does cuts it short.
	if _throw_tail >= 0.0:
		_throw_tail += delta
		var at := ObjectAnimation.throw_time(_throw_tail)
		if walking or not is_on_floor() or at >= AnimationAtlases.length("object_throw") or facing != _object_facing:
			_throw_tail = -1.0
		else:
			_idle_time = 0.0
			ObjectAnimation.pose(_sprite, "object_throw", at, _object_facing)
			return
	if not _fading and hook_state == Hook.IDLE and _air.present(_sprite, velocity, facing):
		_idle_time = 0.0
		return
	if walking:
		_idle_time = 0.0
		AnimationAtlases.gait(_sprite, "stroll" if _strolling else "hook_walk", facing, _gait_phase)
		return
	_idle_time += delta
	var nails := _idle_time - nail_check_after
	if nails >= AnimationAtlases.length("idle_nails", AnimationAtlases.figure_of(_sprite)):
		_idle_time = 0.0
	elif nails >= 0.0:
		AnimationAtlases.pose(_sprite, "idle_nails", facing, nails)
		return
	AnimationAtlases.select(_sprite, "hook_idle", facing)


func _update_hook_trail() -> void:
	if hook_state != Hook.FLYING:
		_hook_trail.clear()
		return
	if _hook_trail.is_empty() or _hook_trail.back().distance_to(hook_tip) >= 5.0:
		_hook_trail.append(hook_tip)
		if _hook_trail.size() > HOOK_TRAIL_LIMIT:
			_hook_trail.pop_front()


const DRIFTING := preload("res://effects/drifting_piece.gd")
var _drifting_head: Sprite2D

func _draw() -> void:
	if _drifting_head != null:
		_drifting_head.hide()
	if _own_chain != null:
		_own_chain.hide()
	if hook_state != Hook.IDLE and hook_state != Hook.WINDUP:
		_draw_hook_tether()
	elif hook_state == Hook.IDLE and carried == null and not _fading:
		_draw_hook_aim()
	_draw_hook_impact()

func _draw_hook_aim() -> void:
	var aim := _aim_direction()
	if aim.is_zero_approx():
		return
	var origin := to_local(hand_position())
	var ink := Color(0.94,0.82,0.97,0.42) if is_instance_valid(candidate) else Color(0.75,0.68,0.82,0.20)
	# Short, quiet aim ticks rather than a full-screen laser or reticle.
	for i in 3:
		var distance := 26.0+float(i)*12.0
		draw_line(origin+aim*distance,origin+aim*(distance+4.0),ink,1.3,true)
	if is_instance_valid(candidate):
		var target := to_local(candidate.global_position)
		draw_arc(target,23.0,0.0,TAU,32,Color(ink,0.48),1.0,true)


const COSMETIC_MOTION := preload("res://effects/cosmetic_motion.gd")
const PAINTED_FX := preload("res://art/painted_texture_source.gd")

func _seen_tip(tip: Vector2, hand_gap: Vector2) -> Vector2:
	if hook_state!=Hook.FLYING:
		return to_local(tip)
	return to_local(tip)+hand_gap*(1.0-smoothstep(0.0,140.0,hand_position().distance_to(tip)))


func _draw_hook_tether() -> void:
	var from := to_local(hand_position())
	var visuals := _sprite.get_parent() as Node2D
	if hook_state == Hook.SWINGING and _hook_swing.active:
		from = to_local(visuals.to_global(_hook_swing.grip(_sprite)))
	else:
		from = to_local(visuals.to_global(_hook_action.visual_hand(_sprite,visuals.to_local(hand_position()))))
	# The chain is measured from a fixed point; what we see leaves her painted hand and joins the real path on the way.
	var hand_gap := from-to_local(hand_position())
	var to := _seen_tip(hook_tip,hand_gap)
	var long_hook: Dictionary = Cosmetics.hook_appearance()
	if hook_state==Hook.FLYING and long_hook.get("cells",Vector2i.ONE)!=Vector2i.ONE and is_instance_valid(hook_target):
		# A scythe leaves her hands from where she held it, not from its head.
		var ahead := float(long_hook.size)*(1.0-float(long_hook.grip.x)-HeldHook.SLIDE)
		var left := to.distance_to(to_local(hook_target.global_position))
		to = to.move_toward(to_local(hook_target.global_position),minf(ahead*(1.0-smoothstep(0.0,140.0,hand_position().distance_to(hook_tip))),left))
	var distance := from.distance_to(to)
	if distance < 1.0:
		return
	var appearance: Dictionary = Cosmetics.hook_appearance()
	var head: Texture2D = appearance.head
	var chain_tint: Color = appearance.chain
	var chain: Texture2D = preload("res://art/ui/chain.png")
	var links: Dictionary = appearance.get("links",{})
	if not links.is_empty():
		if _own_chain==null:
			_own_chain = HookChain.new()
			_own_chain.name = "OwnChain"
			_own_chain.show_behind_parent = true   # the hook at its end covers it
			add_child(_own_chain)
		_own_chain.set_look(links,appearance.get("head_tint",Color.WHITE))
		_own_chain.points[0] = from
	# Short, tapered flight trail. No persistent glow rope.
	for i in range(1, _hook_trail.size()):
		var strength := float(i) / float(HOOK_TRAIL_LIMIT)
		draw_line(_seen_tip(_hook_trail[i - 1],hand_gap), _seen_tip(_hook_trail[i],hand_gap), Color(chain_tint.lerp(Color.WHITE, 0.4), strength * 0.26), 1.0 + strength * 2.0, true)
	# Draw a tension-aware curved metal chain between the real hand and tip.
	# Fully latched hooks remain almost straight. No change to rope physics.
	var slack := 0.85 if hook_state==Hook.FLYING else 0.10
	if hook_state==Hook.PULLING:
		slack = 0.18
	var bend := COSMETIC_MOTION.chain_bend(from,to,velocity,slack,_hook_fx_clock)
	var segments := clampi(ceili(distance/29.0),1,64)
	# Struck, it rings: a wave that dies out while it runs along the links.
	var hum := pow(_hook_impact_left/HOOK_IMPACT_DURATION,1.5)*minf(9.0,distance*0.05)
	var across := (to-from).normalized().orthogonal()
	var beat := (1.0-_hook_impact_left/HOOK_IMPACT_DURATION)*TAU*4.0
	var previous := from
	for k in segments:
		var fraction := float(k+1)/float(segments)
		var next := COSMETIC_MOTION.chain_point(from,to,bend,fraction)+across*hum*sin(fraction*PI*3.0-beat)*sin(fraction*PI)
		if not links.is_empty():
			_own_chain.points[k+1] = next
			previous = next
			continue
		var length := previous.distance_to(next)
		var link_angle := (next-previous).angle()
		var glint := pow(maxf(0.0,cos(float(k)*1.17-_hook_fx_clock*TAU)),6.0)
		var metal := chain_tint.lerp(Color.WHITE,0.30*glint)
		draw_set_transform(previous,link_angle)
		draw_texture_rect_region(chain,Rect2(0,-4.5,length+0.5,9),Rect2(0,0,chain.get_width(),chain.get_height()),metal)
		previous = next
	if not links.is_empty():
		_own_chain.lay(segments)
	var terminal := COSMETIC_MOTION.chain_point(from,to,bend,0.97)
	var head_angle := (to-terminal).angle()
	if hook_state==Hook.FLYING:
		if is_instance_valid(hook_target):
			# Just out of her hand the chain still hangs in a loop; the hook already points where it flies.
			head_angle = lerp_angle((to_local(hook_target.global_position)-to).angle(),head_angle,smoothstep(50.0,150.0,distance))
		head_angle += sin(_hook_fx_clock*TAU*3.0)*0.075
	elif _hook_impact_left>0.0:
		var hit_life := _hook_impact_left/HOOK_IMPACT_DURATION
		head_angle += sin((1.0-hit_life)*TAU*1.8)*hit_life*0.065
	draw_set_transform(to,head_angle)
	if head!=null:
		var head_tint: Color = appearance.get("head_tint",Color.WHITE)
		var shimmer := 0.035*pow(maxf(0.0,sin(_hook_fx_clock*TAU*0.5)),8.0)
		var area := Rect2(-31.0,-14.0,35.0,28.0)
		var long := float(appearance.get("size",33.0))
		var part := Rect2(Vector2.ZERO,head.get_size())
		var cells: Vector2i = appearance.get("cells",Vector2i.ONE)
		if cells!=Vector2i.ONE:
			# Thrown, it whirls round its own shaft; on the target its blade hangs down and hooks in.
			var whirl := _hook_fx_clock*2.2 if hook_state==Hook.FLYING else 0.0
			part = HeldHook.part_at(cells,whirl)
			part = Rect2(part.position*head.get_size(),part.size*head.get_size())
			var tall := long*part.size.y/part.size.x
			area = Rect2(4.0-long,-tall*(0.5 if hook_state==Hook.FLYING else 0.66),long,tall)
		elif long>40.0:
			# A scythe keeps its own shape; the blade, not the shaft, sits on the target.
			var tall := long*float(head.get_height())/float(head.get_width())
			area = Rect2(4.0-long,-tall*0.62,long,tall)
		if not appearance.get("shine",{}).is_empty():
			if _drifting_head==null:
				_drifting_head = DRIFTING.new()
				add_child(_drifting_head)
			_drifting_head.lay(head,area,to,head_angle,head_tint.lerp(Color.WHITE,shimmer),appearance.shine,part)
		else:
			draw_texture_rect_region(head,area,part,head_tint.lerp(Color.WHITE,shimmer))
	draw_set_transform(Vector2.ZERO)


func _draw_hook_impact() -> void:
	if _hook_impact_left <= 0.0:
		return
	if show_feedback_particles and not Cosmetics.hook_appearance().get("strike", {}).is_empty():
		return   # an Eternal hook has a strike of its own (_clash)
	var life := _hook_impact_left / HOOK_IMPACT_DURATION
	var age := 1.0 - life
	var origin := to_local(_hook_impact_origin)
	var tint: Color = Cosmetics.hook_appearance().chain
	var painted_petal := PAINTED_FX.particle("trail_rose_petals")
	# A brief silver ring and painted rose petals fan away from contact.
	draw_arc(origin, 5.0 + age * 23.0, 0.0, TAU, 24, Color(tint.lerp(Color.WHITE, 0.6), life * 0.65), 1.5, true)
	for i in 8:
		var angle := (-_hook_impact_direction).angle() + (float(i) / 7.0 - 0.5) * 2.7
		var axis := Vector2.from_angle(angle)
		var side := axis.orthogonal()
		var p := origin + axis * (4.0 + age * (22.0 + float(i % 3) * 9.0)) + Vector2(0.0, age * age * 11.0)
		var size := 3.2 * life
		var petal := PackedVector2Array([p + axis * size * 1.6, p + side * size * 0.65, p - axis * size, p - side * size * 0.65])
		var color := Color("d990b4") if i % 2 == 0 else tint.lerp(Color.WHITE, 0.55)
		if painted_petal!=null:
			var dims := painted_petal.get_size()
			var extent := dims/maxf(dims.x,dims.y)*(6.0+size*2.0)
			draw_set_transform(p,angle+age*2.2)
			draw_texture_rect(painted_petal,Rect2(-extent*0.5,extent),false,Color(Color.WHITE.lerp(color,0.25),life*0.82))
			draw_set_transform(Vector2.ZERO)
		else:
			draw_colored_polygon(petal,Color(color,life*0.82))


## Pit fall: a soft fade and reform at the spawn point. No lives, no game over.
func fade_and_respawn() -> void:
	_catapult_active = false
	if _fading:
		return
	_fading = true
	GameplayFeedback.play_at(self,"death",global_position+Vector2(0,-45),1.0)
	_hold = 0
	_visuals.position = Vector2.ZERO
	_air.reset()
	_gait_phase = 0.0
	_foot_distance = 0.0
	_ground_travel = 0.0
	_cancel_object_action()
	_casting = false
	release_hook(false)
	_hook_action.cancel()
	_hook_swing.reset()
	_hook_trail.clear()
	_hook_impact_left = 0.0
	_hook_audio.stop_all()
	_animate(0.0)
	if carried:
		var crate := carried
		carried = null
		crate.set_carried(false)
		crate.respawn()
	_animate(0.0)
	faded.emit()
	var tw := create_tween()
	tw.tween_property(_sprite, "modulate:a", 0.0, respawn_fade_out)
	tw.tween_callback(func() -> void:
		global_position = spawn_point
		reset_physics_interpolation()
		velocity = Vector2.ZERO
		_coyote_left = 0.0
		_jump_buffer_left = 0.0
		_hook_buffer_left = 0.0
		_hand_buffer_left = 0.0
		if is_instance_valid(_cam):
			_cam.reset_smoothing()
		GameplayFeedback.play_at(self,"reform",spawn_point+Vector2(0,-45),1.0)
		punch_squash(0.6))
	tw.tween_property(_sprite, "modulate:a", 1.0, respawn_fade_in)
	tw.tween_callback(func() -> void: _fading = false)


func respawn() -> void:
	fade_and_respawn()


func _unhandled_input(event: InputEvent) -> void:
	if not conjuration_enabled or _fading or Controls.scene_veil.active:
		return
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			_mouse_spell_pending = 1
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			_mouse_spell_pending = 2
		else:
			return
		get_viewport().set_input_as_handled()
		


func try_conjure_moonstone() -> bool:
	if not conjuration_enabled or not spell_enabled or _fading or _cast_busy() or carried != null or hook_state != Hook.IDLE or _object_phase != ObjectPhase.NONE:
		return false
	if is_instance_valid(_conjured_stone):
		return false
	var at := global_position + Vector2(58.0 * facing,-66.0)
	var shape := RectangleShape2D.new()
	shape.size = Vector2(46,46)
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.transform = Transform2D(0.0,at)
	query.collision_mask = 7
	if not get_world_2d().direct_space_state.intersect_shape(query,1).is_empty():
		GameplayFeedback.play_at(self,"spell_miss",at)
		return false
	# Reject a destination on the far side of a thin wall as well.
	var ray := PhysicsRayQueryParameters2D.create(global_position+Vector2(0,-66),at,5)
	if not get_world_2d().direct_space_state.intersect_ray(ray).is_empty():
		return false
	var stone := CONJURED_STONE.new()
	stone.hold_seconds = conjuration_hold_seconds
	stone.released_seconds = conjuration_released_seconds
	stone.position = get_parent().to_local(at)
	get_parent().add_child(stone)
	_conjured_stone = stone
	GameplayFeedback.play_at(self,"spell_launch",at)
	return true
