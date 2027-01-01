class_name GhostGirlSprings
extends Node
## Gentle secondary motion for ghost_girl_two_legs_rigged.glb: hair and skirt only.
## Call once, after the model is in the scene:
##     var springs := GhostGirlSprings.setup($Path/To/Skeleton3D, $Path/To/AnimationPlayer)
## The AnimationPlayer is given so the old hair keyframes can be muted: the springs
## move the hair instead. The skirt keeps its keyframes, because they clear the legs.
## After a teleport or respawn:
##     springs.reset()

## Higher stiffness = calmer. Higher drag = stops swinging sooner.
## push = how much starts, stops and turns are felt, wind = how much steady speed trails;
## max_push caps both together. influence = how much of the spring is mixed in.
const HAIR := {"stiffness": 0.9, "drag": 0.4, "gravity": 0.12, "tip_softness": 0.6, "push": 0.14, "wind": 0.05, "max_push": 0.24, "influence": 1.0}
const SKIRT := {"stiffness": 8.0, "drag": 0.5, "gravity": 0.0, "tip_softness": 0.8, "push": 0.6, "wind": 0.0, "max_push": 0.8, "influence": 0.35}
const SETTLE := 0.25 # seconds until a new speed feels normal

var hair: SpringBoneSimulator3D
var skirt: SpringBoneSimulator3D
var _sk: Skeleton3D
var _cfg := [HAIR, SKIRT]
var _probe := [Vector3(0, 1.2, -0.25), Vector3(0, 0.65, -0.2)] # a point in the hair, one in the skirt
var _last := [Vector3.ZERO, Vector3.ZERO]
var _slow := [Vector3.ZERO, Vector3.ZERO]
var _fresh := true

static func setup(sk: Skeleton3D, player: AnimationPlayer, hair_cfg := HAIR, skirt_cfg := SKIRT) -> GhostGirlSprings:
	var me := GhostGirlSprings.new()
	me.name = "GhostGirlSprings"
	me._sk = sk
	me._cfg = [hair_cfg, skirt_cfg]
	mute_hair_keys(player)
	# Fixed physics steps, so she moves the same on slow and fast phones.
	sk.modifier_callback_mode_process = Skeleton3D.MODIFIER_CALLBACK_MODE_PROCESS_PHYSICS
	me.hair = _springs(sk, "HairSprings", "Hair", range(2, 15), hair_cfg, 0.02) # Hair01 is unused
	_capsule(me.hair, "Spine", 0.07, 0.24, Vector3(0, 0.1, 0))
	me.skirt = _springs(sk, "SkirtSprings", "Skirt", range(1, 13), skirt_cfg, 0.015)
	for side in ["Left", "Right"]:
		_capsule(me.skirt, side + "UpperLeg", 0.07, 0.44, Vector3(0, 0.23, 0))
	sk.add_child(me)
	return me

static func mute_hair_keys(player: AnimationPlayer) -> void:
	for a in player.get_animation_list():
		var anim := player.get_animation(a)
		for t in anim.get_track_count():
			if anim.track_get_path(t).get_concatenated_subnames().begins_with("Hair"):
				anim.track_set_enabled(t, false)

func reset() -> void:
	_fresh = true
	hair.reset()
	skirt.reset()

func _physics_process(delta: float) -> void:
	var sims := [hair, skirt]
	for i in 2:
		var p: Vector3 = _sk.global_transform * _probe[i]
		if _fresh:
			_last[i] = p
			_slow[i] = Vector3.ZERO
		var v: Vector3 = (p - _last[i]) / delta
		_last[i] = p
		_slow[i] = _slow[i].lerp(v, 1.0 - exp(-delta / SETTLE))
		sims[i].external_force = ((_slow[i] - v) * _cfg[i].push - v * _cfg[i].wind).limit_length(_cfg[i].max_push)
	_fresh = false

static func _springs(sk: Skeleton3D, node_name: String, prefix: String, ids: Array, v: Dictionary, radius: float) -> SpringBoneSimulator3D:
	var sim := SpringBoneSimulator3D.new()
	sim.name = node_name
	sk.add_child(sim)
	sim.influence = v.influence
	sim.setting_count = ids.size()
	var soft := Curve.new() # roots firm, tips softer
	soft.add_point(Vector2(0, 1))
	soft.add_point(Vector2(1, v.tip_softness))
	for i in ids.size():
		var n := "%s%02d" % [prefix, ids[i]]
		sim.set_root_bone_name(i, n + "_1")
		sim.set_end_bone_name(i, n + "_4")
		sim.set_extend_end_bone(i, true)
		sim.set_end_bone_direction(i, SkeletonModifier3D.BONE_DIRECTION_PLUS_Y)
		sim.set_end_bone_length(i, 0.1)
		sim.set_stiffness(i, v.stiffness)
		sim.set_stiffness_damping_curve(i, soft)
		sim.set_drag(i, v.drag)
		sim.set_gravity(i, v.gravity)
		sim.set_radius(i, radius)
		# Ignore plain travel through the level; only body motion counts.
		sim.set_center_from(i, SpringBoneSimulator3D.CENTER_FROM_BONE)
		sim.set_center_bone_name(i, "Root")
		sim.set_enable_all_child_collisions(i, true)
	return sim

static func _capsule(sim: SpringBoneSimulator3D, bone: String, r: float, height: float, offset: Vector3) -> void:
	var c := SpringBoneCollisionCapsule3D.new()
	c.name = bone + "Guard"
	c.radius = r
	c.height = height
	sim.add_child(c)
	c.bone_name = bone
	c.position_offset = offset
