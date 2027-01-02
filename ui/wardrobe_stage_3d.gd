extends Control
## The Wardrobe's 3D view. She and everything she wears are raised out of their own paintings
## (art/player/girl, art/parlour/world), so every cosmetic that exists in the game exists here.
## Drag to turn her, wheel or pinch to come closer, double tap to let go. Display only.
## Her rigged models are the owner's files and not in the repository: MODEL is she, LEGGY the two-legged skin in its
## white dress, with springs in her hair. Where the one she is shown with is installed she is that model, turns all
## the way round and wears every dress that fits. Hairstyles and shoes have no model yet: with those on,
## or without the file, she is raised from her sheets, which show one side of her and turn up to MAX_YAW.
const ATLASES := preload("res://player/animation_atlases.gd")
const ACCESSORIES := preload("res://effects/cosmetic_accessories.gd")
const PAINTED := preload("res://art/painted_texture_source.gd")
const DRIFTING := preload("res://effects/drifting_piece.gd")
const CHAIN := preload("res://effects/hook_chain.gd")
const STRIKE := preload("res://effects/eternal_strike.gd")
const CHAIN_3D := preload("res://ui/wardrobe_chain.gdshader")
const RELIEF := preload("res://ui/wardrobe_relief.gdshader")
const MODEL := "res://art/player/model/ghost_girl.glb"
const LEGGY := "res://art/player/model/ghost_girl_two_legs.glb"
const LEGGY_SKIN := "two_legs"
const SATIN := Color(1.34, 1.27, 1.17)               ## brings the grey cloth of LEGGY to the white of her sheets
const GOWN := preload("res://ui/wardrobe_gown.gdshader")
const MODEL_SCALE := 62.0 / ATLASES.ART_SCALE / UNIT ## her sheets were rendered at 62 game pixels to a model unit
const PAINTED_FROM := deg_to_rad(55.0)               ## how far she was turned for her sheets
const HEAD_WRAP := preload("res://effects/head_wrap.gd")
const HEAD_MODELS := "res://art/parlour/models/"      ## made by tools/character/studio/head_models.py
const CLIP := "hook_idle"
const UNIT := 100.0              ## sheet pixels to one unit
const AXIS := 88.0               ## the column of a cell she turns around
const MAX_YAW := deg_to_rad(38.0)
const MAX_PITCH := deg_to_rad(20.0)
const NEAR := 3.6
const FAR := 7.2
@export_range(0.05, 0.5, 0.01) var girl_depth := 0.24
@export_range(0.0, 45.0, 1.0) var sway_degrees := 24.0
var look: Dictionary = {}
var yaw := 0.0
var pitch := 0.06
var distance := 5.9
var touched := false             ## until she is dragged she turns slowly by herself
var pieces: Dictionary = {}      ## slot -> Node3D
var _speed := 0.0
var _clock := 0.0
var _frame := -1
var _fingers: Dictionary = {}
var _girl: ShaderMaterial
var _painted: MeshInstance3D
var _model: Node3D               ## null until it is loaded, or for good without the file
var _loading := false
var _first: Node3D               ## MODEL
var _first_bones: Skeleton3D
var _leggy: Node3D               ## LEGGY, loaded when that skin is first looked at
var _leggy_bones: Skeleton3D
var _leggy_loading := false
var _leggy_asked := false
var _springs: GhostGirlSprings
var _figure := ""                ## which set of sheets she is shown with
var _skeleton: Skeleton3D
var _dress_mesh: MeshInstance3D
var _own_dress: Mesh
var _own_cloth: StandardMaterial3D
var _gown_mesh: ArrayMesh
var _gown: ShaderMaterial
var _viewport: SubViewport
var _turn: Node3D
var _camera: Camera3D

func _ready() -> void:
	# She turns between physics ticks; smoothed over them she would lag behind the finger.
	for moving: Node in [$View/World/Turn, $View/World/Camera]:
		moving.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_viewport = $View/World
	_turn = $View/World/Turn
	_camera = $View/World/Camera
	var her := _relief(ATLASES.CELL / UNIT, Vector2i(56, 72), girl_depth)
	her.name = "Girl"
	her.position = _at(ATLASES.CELL * 0.5)
	_turn.add_child(her)
	_girl = her.material_override as ShaderMaterial
	_painted = her
	_loading = ResourceLoader.exists(MODEL) and ResourceLoader.load_threaded_request(MODEL) == OK
	visibility_changed.connect(_visibility)
	_visibility()
	set_look(look)

func _visibility() -> void:
	var shown := is_visible_in_tree()
	set_process(shown)
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS if shown else SubViewport.UPDATE_DISABLED
	_fingers.clear()

## A point of a cell in the space she turns in.
static func _at(cell: Vector2, depth: float = 0.0) -> Vector3:
	return Vector3(cell.x - AXIS, ATLASES.ORIGIN.y - cell.y, depth * UNIT) / UNIT

## The same for the sheets' attachment points, which count in world pixels from her feet.
static func _from_feet(point: Vector2, depth: float = 0.0) -> Vector3:
	return _at(ATLASES.ORIGIN + point / ATLASES.ART_SCALE, depth)

static func _relief(extent: Vector2, detail: Vector2i, thickness: float) -> MeshInstance3D:
	var plane := PlaneMesh.new()
	plane.orientation = PlaneMesh.FACE_Z
	plane.size = extent
	plane.subdivide_width = detail.x
	plane.subdivide_depth = detail.y
	var own := ShaderMaterial.new()
	own.shader = RELIEF
	own.set_shader_parameter("plane", extent)
	own.set_shader_parameter("thickness", thickness)
	var piece := MeshInstance3D.new()
	piece.mesh = plane
	piece.material_override = own
	# The outline is moved by the shader, so the engine must not cull by the flat plane.
	piece.extra_cull_margin = 1.0
	return piece

## A cosmetic's own painting, `width` world pixels wide.
static func _painting(texture: Texture2D, width: float, tint: Color, thickness: float, glow: float = 0.0) -> MeshInstance3D:
	var dims := texture.get_size()
	var piece := _relief(dims / maxf(dims.x, dims.y) * width / ATLASES.ART_SCALE / UNIT, Vector2i(32, 32), thickness)
	var own := piece.material_override as ShaderMaterial
	own.set_shader_parameter("body", texture)
	own.set_shader_parameter("tint", tint)
	own.set_shader_parameter("glow", glow)
	own.set_shader_parameter("softness", maxf(1.0, log(dims.x / 64.0) / log(2.0)))
	return piece

static func _drifting(piece: MeshInstance3D, shine: Dictionary) -> MeshInstance3D:
	DRIFTING.apply(piece.material_override as ShaderMaterial, shine)
	return piece

## Waits for the model if it is still loading.
func finish_loading() -> void:
	_finish_leggy()
	if not _loading:
		return
	_loading = false
	var scene := ResourceLoader.load_threaded_get(MODEL) as PackedScene
	if scene == null:
		return
	var girl := scene.instantiate() as Node3D
	_skeleton = girl.find_child("Skeleton3D", true, false) as Skeleton3D
	var motion := girl.find_child("AnimationPlayer", true, false) as AnimationPlayer
	_dress_mesh = girl.find_child("Dress", true, false) as MeshInstance3D
	if _skeleton == null or motion == null or _dress_mesh == null or not motion.has_animation("idle"):
		push_warning("%s is not her rigged model; the Wardrobe shows her painted figure." % MODEL)
		girl.free()
		return
	_first = girl
	_first_bones = _skeleton
	_stand(girl, "Model")
	motion.play("idle")
	motion.seek(0.0, true)
	_prepare_gown()
	set_look(look)

func _stand(girl: Node3D, as_name: String) -> void:
	girl.name = as_name
	girl.rotation.y = PAINTED_FROM
	girl.scale = Vector3.ONE * MODEL_SCALE
	_turn.add_child(girl)

func _finish_leggy() -> void:
	if not _leggy_loading:
		return
	_leggy_loading = false
	var scene := ResourceLoader.load_threaded_get(LEGGY) as PackedScene
	var girl := scene.instantiate() as Node3D if scene != null else null
	if girl == null:
		return
	var bones := girl.find_child("Skeleton3D", true, false) as Skeleton3D
	var motion := girl.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var cloth := girl.find_child("Dress", true, false) as MeshInstance3D
	if bones == null or motion == null or cloth == null or not motion.has_animation("idle"):
		push_warning("%s is not her rigged model; the Wardrobe shows her painted figure." % LEGGY)
		girl.free()
		return
	_leggy = girl
	_leggy_bones = bones
	var satin := cloth.get_active_material(0).duplicate() as StandardMaterial3D
	satin.albedo_color = SATIN
	cloth.material_override = satin
	_stand(girl, "Leggy")
	motion.get_animation("idle").loop_mode = Animation.LOOP_LINEAR
	motion.play("idle")
	_springs = GhostGirlSprings.setup(bones, motion)
	set_look(look)

## The dress once more, remembering where each spot was in the pose the first cell was painted in.
func _prepare_gown() -> void:
	_own_dress = _dress_mesh.mesh
	_own_cloth = _dress_mesh.get_active_material(0).duplicate() as StandardMaterial3D
	var arrays := _own_dress.surface_get_arrays(0)
	var at := _posed(arrays)
	var across := PackedVector2Array()
	var deep := PackedVector2Array()
	across.resize(at.size())
	deep.resize(at.size())
	for i in at.size():
		across[i] = Vector2(at[i].x, at[i].y)
		deep[i] = Vector2(at[i].z, 0.0)
	arrays[Mesh.ARRAY_TEX_UV] = across
	arrays[Mesh.ARRAY_TEX_UV2] = deep
	_gown_mesh = ArrayMesh.new()
	_gown_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_gown = ShaderMaterial.new()
	_gown.shader = GOWN

## Where her bones carry the dress right now.
func _posed(arrays: Array) -> PackedVector3Array:
	var skin := _dress_mesh.skin
	var carry: Array[Transform3D] = []
	for i in skin.get_bind_count():
		var bone := skin.get_bind_bone(i)
		if bone < 0:
			bone = _skeleton.find_bone(skin.get_bind_name(i))
		carry.append(_skeleton.get_bone_global_pose(bone) * skin.get_bind_pose(i))
	var at: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var each := weights.size() / at.size()
	for i in at.size():
		var moved := Vector3.ZERO
		for k in range(i * each, i * each + each):
			if weights[k] > 0.0:
				moved += carry[bones[k]] * at[i] * weights[k]
		at[i] = moved
	return at

func is_modelled() -> bool:
	return _model != null and _model.visible

func set_look(value: Dictionary) -> void:
	look = value.duplicate(true)
	if _turn == null:
		return
	var clothes := Cosmetics.clothes_for(look)
	_figure = ATLASES.figure(clothes)
	# Her model knows only her own white dress, hair and bare feet; anything else is shown painted.
	var plain: bool = clothes.outfit == "" and clothes.hair == "" and clothes.shoes == "" and clothes.color == Color.WHITE
	var leggy := _figure == LEGGY_SKIN
	if leggy and not _leggy_asked:
		_leggy_asked = true
		_leggy_loading = ResourceLoader.exists(LEGGY) and ResourceLoader.load_threaded_request(LEGGY) == OK
	if _leggy != null:
		if leggy and plain and not _leggy.visible:
			_springs.reset()
		_leggy.visible = leggy and plain
	if _first != null:
		_first.visible = not leggy and look.get("hairstyle", {}).is_empty() and look.get("shoes", {}).is_empty()
	_model = _leggy if leggy else _first
	_skeleton = _leggy_bones if leggy else _first_bones
	_painted.visible = not is_modelled()
	if not is_modelled():
		yaw = clampf(wrapf(yaw, -PI, PI), -MAX_YAW, MAX_YAW)
	_dress(clothes)
	for slot: String in pieces:
		pieces[slot].free()
	pieces.clear()
	for slot: String in ["wings", "headpiece", "companion", "spell_glow", "trail", "hook"]:
		var instance: Dictionary = look.get(slot, {})
		var id := str(instance.get("id", ""))
		var texture := Cosmetics.hook_texture_for(instance) if slot == "hook" else Cosmetics.wearable_texture(id)
		if texture == null:
			continue
		var piece := _make(slot, id, instance, texture)
		piece.name = slot.to_pascal_case()
		_turn.add_child(piece)
		pieces[slot] = piece
	_frame = -1
	_animate()
	_show_strike()

func _dress(clothes: Dictionary) -> void:
	var sheet: String = ATLASES.Sheets.CLIPS[CLIP].sheet
	var outfit := str(clothes.outfit)
	var hair := str(clothes.hair)
	var shoes: Texture2D = ATLASES.texture(sheet, "body", str(clothes.shoes)) if clothes.shoes != "" else null
	_girl.set_shader_parameter("body", ATLASES.layer(sheet, "body", clothes))
	_girl.set_shader_parameter("dress", ATLASES.layer(sheet, "dress", clothes))
	_girl.set_shader_parameter("hair", ATLASES.locks(sheet, clothes))
	_girl.set_shader_parameter("tie", ATLASES.texture(sheet, "tie", hair) if hair != "" else null)
	_girl.set_shader_parameter("shoes", shoes)
	_girl.set_shader_parameter("use_shoes", shoes != null)
	_girl.set_shader_parameter("knee", ATLASES.knee_of(clothes))
	_girl.set_shader_parameter("dress_color", clothes.color)
	if _first == null:
		return
	if outfit == "":
		_dress_mesh.mesh = _own_dress
		_dress_mesh.material_override = _own_cloth
		_own_cloth.albedo_color = clothes.color
	else:
		_dress_mesh.mesh = _gown_mesh
		_dress_mesh.material_override = _gown
		_gown.set_shader_parameter("gown", ATLASES.texture(sheet, "dress", outfit))
		_gown.set_shader_parameter("dress_color", clothes.color)

## Sizes and strengths of tint are the game's own (effects/cosmetic_accessories.gd).
func _make(slot: String, id: String, instance: Dictionary, texture: Texture2D) -> Node3D:
	var tint := Cosmetics.look_tint(instance)
	match slot:
		"wings":
			return _wings(id, texture, Color.WHITE.lerp(tint, 0.32))
		"headpiece":
			if HEAD_WRAP.has(id):
				var bent := MeshInstance3D.new()
				bent.mesh = HEAD_WRAP.solid(id, texture.get_size())
				var paper := StandardMaterial3D.new()
				paper.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				paper.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
				paper.cull_mode = BaseMaterial3D.CULL_DISABLED
				paper.albedo_texture = texture
				paper.albedo_color = Color.WHITE.lerp(tint, 0.28)
				bent.material_override = paper
				return bent
			var path := HEAD_MODELS + id + ".glb"
			if is_modelled() and ResourceLoader.exists(path):
				# The thing itself, so that it is right from every side.
				var shape := (load(path) as PackedScene).instantiate() as Node3D
				var paint := ShaderMaterial.new()
				paint.shader = preload("res://ui/wardrobe_headpiece.gdshader")
				paint.set_shader_parameter("tint", Color.WHITE.lerp(tint, 0.55))
				paint.set_shader_parameter("drift", Cosmetics.drift(id))
				for part: MeshInstance3D in shape.find_children("*", "MeshInstance3D", true, false):
					part.material_override = paint
				# Curled flat against her head; her modelled hair is thicker than the head they were made on.
				if id == "horns_ember":
					shape.get_child(0).scale = Vector3(1.16, 1.0, 1.0)
				return shape
			var made: bool = ACCESSORIES.MODELLED.has(id)
			var piece := _drifting(_painting(texture, ACCESSORIES.MODELLED_SIZE if made else 38.0, Color.WHITE.lerp(tint, 0.55 if made else 0.28), 0.05), Cosmetics.shine(id))
			return piece
		"companion":
			var cells := Cosmetics.cells(id)
			if cells != Vector2i.ONE:
				var extent := Vector2.ONE * float(Cosmetics.item(id).size) / ATLASES.ART_SCALE / UNIT
				var pet := _drifting(_relief(extent, Vector2i(4, 4), 0.0), Cosmetics.shine(id))
				var own := pet.material_override as ShaderMaterial
				own.set_shader_parameter("body", texture)
				own.set_shader_parameter("tint", Color.WHITE.lerp(tint, 0.30))
				pet.set_meta("cells", cells)
				return pet
			return _drifting(_painting(texture, 26.0, Color.WHITE.lerp(tint, 0.30), 0.07, 0.3), Cosmetics.shine(id))
		"spell_glow":
			return _drifting(_painting(texture, 24.0, Color(Color.WHITE.lerp(tint, 0.35), 0.9), 0.05, 1.0), Cosmetics.shine(id))
		"trail":
			return _trail(id, texture, Color.WHITE.lerp(tint, 0.44))
	var held: Dictionary = Cosmetics.hook_appearance_for(instance)
	var hook := _hook(held)
	if not held.get("links", {}).is_empty():
		hook.add_child(_chain(held))
	return hook

const CHAIN_LONG := 42.0 / ATLASES.ART_SCALE / UNIT
## An Eternal hook's own chain hangs from her hand.
func _chain(held: Dictionary) -> MeshInstance3D:
	var strip := PlaneMesh.new()
	strip.orientation = PlaneMesh.FACE_Z
	strip.size = Vector2(20.0 * 0.8 / ATLASES.ART_SCALE / UNIT, CHAIN_LONG)
	strip.subdivide_depth = 12
	strip.center_offset.y = -CHAIN_LONG * 0.5
	var own := ShaderMaterial.new()
	own.shader = CHAIN_3D
	own.set_shader_parameter("links", CHAIN.LINKS)
	own.set_shader_parameter("stretches", 2.0)
	own.set_shader_parameter("loose", 2.0)
	own.set_shader_parameter("tint", held.get("head_tint", Color.WHITE))
	CHAIN.dress(own, held.links)
	var hanging := MeshInstance3D.new()
	hanging.name = "OwnChain"
	hanging.mesh = strip
	hanging.material_override = own
	return hanging

var _struck := ""
## Trying on an Eternal hook shows once how it bites, in front of its blade.
func _show_strike() -> void:
	var instance: Dictionary = look.get("hook", {})
	var held := Cosmetics.hook_appearance_for(instance)
	var which := str([instance.get("id", ""), instance.get("tint", 0)])
	if which != _struck and not held.get("strike", {}).is_empty() and pieces.has("hook") and is_visible_in_tree():
		var at := _camera.unproject_position((pieces.hook as Node3D).global_position) + Vector2(size.y * 0.06, 0.0)
		STRIKE.strike(self, global_position + at, Vector2(0.9, -0.5), held.strike, held.get("head_tint", Color.WHITE), 1.0)
	_struck = which

## Two halves on a hinge between her shoulder blades, so they beat towards and away from us.
func _wings(id: String, texture: Texture2D, tint: Color) -> Node3D:
	var both := Node3D.new()
	var width: float = (95.0 if id == "wings_pale_moth" else 88.0) / ATLASES.ART_SCALE / UNIT
	var clasp := 0.34 if id == "wings_nocturne" else 0.46
	for side: float in [-1.0, 1.0]:
		var hinge := Node3D.new()
		var half := _relief(Vector2(width * 0.5, width), Vector2i(20, 32), 0.035)
		var own := half.material_override as ShaderMaterial
		own.set_shader_parameter("body", texture)
		own.set_shader_parameter("tint", tint)
		own.set_shader_parameter("region", Vector4(0.0 if side < 0.0 else 0.5, 0.0, 0.5, 1.0))
		own.set_shader_parameter("softness", 3.0)
		half.position = Vector3(side * width * 0.25, (clasp - 0.5) * width, 0.0)
		hinge.add_child(half)
		both.add_child(hinge)
	return both

func _hook(held: Dictionary) -> Node3D:
	var path := str(held.get("model", ""))
	if path != "" and ResourceLoader.exists(path):
		# Its own origin is where she holds it, and it is one unit long.
		var whole := (load(path) as PackedScene).instantiate() as Node3D
		whole.scale = Vector3.ONE * float(held.size) / ATLASES.ART_SCALE / UNIT
		whole.rotation.y = 0.5   # the end of the shaft passes in front of her skirt, not through it
		var metal := ShaderMaterial.new()
		metal.shader = preload("res://ui/wardrobe_weapon.gdshader")
		metal.set_shader_parameter("tint", held.get("head_tint", Color.WHITE))
		var flame: Variant = Cosmetics.item(str(look.hook.id)).get("flame")
		if flame is Color:
			metal.set_shader_parameter("flame", Vector3(flame.r, flame.g, flame.b))
		for part: MeshInstance3D in whole.find_children("*", "MeshInstance3D", true, false):
			part.material_override = metal
		var fist := Node3D.new()
		fist.set_meta("angle", float(held.get("grip_angle", 0.21)))
		fist.add_child(whole)
		return fist
	var texture: Texture2D = held.head
	var cells: Vector2i = held.get("cells", Vector2i.ONE)
	if cells != Vector2i.ONE:
		# Its model is not installed: one of its painted views, held as held_hook.gd holds it.
		var view := texture.get_size() / Vector2(cells)
		var extent := view * (float(held.size) / view.x / ATLASES.ART_SCALE / UNIT)
		var painted := _drifting(_relief(extent, Vector2i(32, 32), 0.05), held.get("shine", {}))
		var own := painted.material_override as ShaderMaterial
		own.set_shader_parameter("body", texture)
		own.set_shader_parameter("tint", held.get("head_tint", Color.WHITE))
		own.set_shader_parameter("region", Vector4(0.0, 0.0, 1.0 / cells.x, 1.0 / cells.y))
		own.set_shader_parameter("softness", maxf(1.0, log(view.x / 64.0) / log(2.0)))
		var middle: Vector2 = (Vector2(0.5, 0.5) - held.grip) * extent
		painted.position = Vector3(middle.x, -middle.y, 0.0)
		var palm := Node3D.new()
		palm.set_meta("angle", float(held.get("grip_angle", 0.21)))
		palm.add_child(painted)
		return palm
	var used := Rect2(Vector2.ZERO, texture.get_size())
	var pixels := texture.get_image()
	if pixels != null and (not pixels.is_compressed() or pixels.decompress() == OK):
		used = Rect2(pixels.get_used_rect())
	# held_hook.gd measures its size and its grip on the painted part, whatever margin the file has.
	var longest := maxf(texture.get_width(), texture.get_height())
	var piece := _drifting(_painting(texture, float(held.get("size", 33.0)) * longest / used.size.x, held.get("head_tint", Color.WHITE), 0.05), held.get("shine", {}))
	var grip: Vector2 = used.position + held.get("grip", Vector2(0.13, 0.62)) * used.size - texture.get_size() * 0.5
	var scale_of := (piece.mesh as PlaneMesh).size.x / texture.get_width()
	piece.position = Vector3(-grip.x, grip.y, 0.0) * scale_of
	var hand := Node3D.new()
	hand.set_meta("angle", float(held.get("grip_angle", 0.21)))
	hand.add_child(piece)
	return hand

func _trail(id: String, texture: Texture2D, tint: Color) -> Node3D:
	var stream: Dictionary = ACCESSORIES.STREAMS.get(id, {})
	var shine: Dictionary = Cosmetics.shine(id)
	var falling: bool = id == "trail_rose_petals" or stream.get("falling", false)
	var mote := PAINTED.particle(id)
	var motes := CPUParticles3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 0.16
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	paint.vertex_color_use_as_albedo = true
	paint.albedo_texture = mote if mote != null else texture
	if not stream.is_empty():
		paint.albedo_texture = texture
		paint.particles_anim_h_frames = int(texture.get_width() / float(texture.get_height()))
		paint.particles_anim_v_frames = 1
		paint.particles_anim_loop = false
		motes.anim_offset_max = 1.0
		quad.size *= 1.3
	if falling:
		quad.size *= ACCESSORIES.PETALS
	quad.material = paint
	motes.mesh = quad
	motes.amount = 22
	motes.lifetime = 3.0
	motes.preprocess = 3.0
	motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	motes.emission_ring_axis = Vector3.UP
	motes.emission_ring_radius = 0.95
	motes.emission_ring_inner_radius = 0.6
	motes.emission_ring_height = 0.3
	motes.direction = Vector3.UP
	motes.spread = 35.0
	motes.initial_velocity_min = 0.05
	motes.initial_velocity_max = 0.2
	motes.gravity = Vector3(0.0, -0.16 if falling else 0.10, 0.0)
	motes.angle_max = 360.0
	motes.angular_velocity_min = -60.0
	motes.angular_velocity_max = 60.0
	motes.scale_amount_min = 0.5
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.15, 0.6, 1.0])
	fade.colors = PackedColorArray([Color(tint, 0.0), Color(tint, 0.85), Color(tint, 0.6), Color(tint, 0.0)])
	motes.color_ramp = fade
	if int(shine.get("living", 0)) == Cosmetics.LIVING.flame:
		# Embers: bright, then their own colour, then ash.
		fade.colors = PackedColorArray([Color(tint * 1.5, 0.0), Color(tint * 1.5, 0.95), Color(tint * (shine.living_light as Color), 0.7), Color(tint * Color("6a5470"), 0.0)])
	if float(shine.get("drift", 0.0)) > 0.0:
		var colours := Gradient.new()
		colours.offsets = PackedFloat32Array([0.0, 0.25, 0.5, 0.75, 1.0])
		colours.colors = PackedColorArray([Color("ffb0c8"), Color("ffe6a8"), Color("b0ffd8"), Color("a8d8ff"), Color("dcb8ff")])
		motes.color_initial_ramp = colours
	motes.position.y = 1.9 if falling else 0.25
	return motes

func _process(delta: float) -> void:
	if _loading and ResourceLoader.load_threaded_get_status(MODEL) != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		finish_loading()
	if _leggy_loading and ResourceLoader.load_threaded_get_status(LEGGY) != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		_finish_leggy()
	_clock += minf(delta, 0.1)
	if not touched and is_modelled():
		yaw = wrapf(yaw + delta * 0.35, -PI, PI)
	elif not touched:
		yaw = lerp_angle(yaw, sin(_clock * 0.55) * deg_to_rad(sway_degrees), 1.0 - exp(-delta * 3.0))
	elif _fingers.is_empty() and absf(_speed) > 0.01:
		_turn_to(yaw + _speed * delta)
		_speed *= exp(-delta * 5.0)
	_animate()

func _animate() -> void:
	_turn.rotation.y = yaw
	var middle := Vector3(0.0, 1.16, 0.0)
	_camera.position = middle + Vector3(0.0, sin(pitch), cos(pitch)) * distance
	_camera.look_at_from_position(_camera.position, middle)
	var clip := {}
	for point: String in ["hands", "grip", "head", "back"]:
		clip[point] = ATLASES.points(CLIP, point, _figure)
	var cell := ATLASES.frame_at(CLIP, _clock, _figure)
	if cell != _frame:
		_frame = cell
		var on_sheet := ATLASES.region(CLIP, cell)
		var whole := ATLASES.CELL * ATLASES.COLUMNS
		_girl.set_shader_parameter("region", Vector4(on_sheet.position.x / whole.x, on_sheet.position.y / whole.y, on_sheet.size.x / whole.x, on_sheet.size.y / whole.y))
	var hanging := pieces.hook.get_node_or_null("OwnChain") as Node3D if pieces.has("hook") else null
	for slot: String in pieces:
		if is_modelled() and slot in ["headpiece", "wings", "hook", "spell_glow"]:
			_place_on_model(slot, pieces[slot], clip, cell)
		else:
			_place(slot, pieces[slot], clip, cell)
	if hanging != null:
		# Straight down whatever the hook does, and turned towards us.
		hanging.transform.basis = (pieces.hook as Node3D).basis.orthonormalized().inverse() * Basis(Vector3.UP, -yaw)

## A point of her rig in the space she turns in; only its lean is kept, not the bone's own axes.
func _bone(bone: String) -> Transform3D:
	var index := _skeleton.find_bone(bone)
	var moved := _skeleton.get_bone_global_pose(index) * _skeleton.get_bone_global_rest(index).affine_inverse()
	var on_her := _model.transform * (_model.global_transform.affine_inverse() * _skeleton.global_transform)
	return Transform3D((on_her.basis * moved.basis).orthonormalized(), on_her * _skeleton.get_bone_global_pose(index).origin)

func _place_on_model(slot: String, piece: Node3D, clip: Dictionary, cell: int) -> void:
	match slot:
		"headpiece":
			var crown := _bone("HaloPoint")
			var own: Dictionary = ACCESSORIES.head_of(_figure)
			piece.basis = crown.basis * Basis.from_scale(Vector3.ONE * MODEL_SCALE * float(own.size))
			piece.position = crown.origin + crown.basis.z * float(own.forward) * MODEL_SCALE
		"wings":
			var back := _bone("WingsPoint")
			piece.transform = back
			_beat(piece)
		"hook":
			piece.position = _bone("LeftGripPoint").origin
			piece.rotation = Vector3(0.0, 0.0, -(float(clip.grip[cell * 4 + 2]) + float(piece.get_meta("angle"))))
		"spell_glow":
			piece.position = _bone("LeftGripPoint").origin + Vector3(0.0, 0.55 + sin(_clock * 2.0) * 0.05, 0.0)
			piece.rotation = Vector3(0.0, -yaw, sin(_clock * 0.8) * 0.2)

func _beat(wings: Node3D) -> void:
	var pale := str(look.wings.id) == "wings_pale_moth"
	var angle := 0.42 + sin(_clock * (2.6 if pale else 1.5)) * (0.26 if pale else 0.14)
	(wings.get_child(0) as Node3D).rotation.y = -angle
	(wings.get_child(1) as Node3D).rotation.y = angle

func _place(slot: String, piece: Node3D, clip: Dictionary, cell: int) -> void:
	var head := Vector3(clip.head[cell * 3], clip.head[cell * 3 + 1], clip.head[cell * 3 + 2])
	match slot:
		"headpiece":
			var id := str(look.headpiece.id)
			if HEAD_WRAP.has(id):
				var own: Dictionary = ACCESSORIES.head_of(_figure)
				piece.position = _from_feet(Vector2(head.x, head.y))
				piece.basis = Basis(Vector3.BACK, -head.z) * Basis(Vector3.UP, PAINTED_FROM) * Basis.from_scale(Vector3.ONE * MODEL_SCALE * float(own.size))
				return
			var up := Vector2.UP.rotated(head.z)
			var lift := 0.0
			var depth := girl_depth * 0.95
			if ACCESSORIES.MODELLED.has(id):
				if ACCESSORIES.MODELLED[id].get("behind", false):
					depth = -girl_depth * 0.8
			else:
				lift = -6.0
			piece.position = _from_feet(Vector2(head.x, head.y) + up * lift, depth)
			piece.rotation.z = -head.z
		"wings":
			piece.position = _from_feet(Vector2(clip.back[cell * 3], clip.back[cell * 3 + 1]), -girl_depth * 0.9)
			piece.rotation.z = -float(clip.back[cell * 3 + 2])
			_beat(piece)
		"hook":
			piece.position = _from_feet(Vector2(clip.grip[cell * 4], clip.grip[cell * 4 + 1]), girl_depth * 0.3)
			piece.rotation.z = -(float(clip.grip[cell * 4 + 2]) + float(piece.get_meta("angle")))
		"companion":
			# It flies all the way round her, in front and behind.
			var angle := _clock * 0.45 + 2.4
			piece.position = Vector3(cos(angle) * 1.05, 1.75 + sin(_clock * 2.0) * 0.08, sin(angle) * 0.85)
			piece.rotation.y = -yaw
			if piece.has_meta("cells"):
				var cells: Vector2i = piece.get_meta("cells")
				var part := ACCESSORIES.pet_cell(cells, _clock, 1)
				((piece as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("region", Vector4(part.position.x, part.position.y, part.size.x, part.size.y))
		"spell_glow":
			var hands := Vector2(clip.hands[cell * 2], clip.hands[cell * 2 + 1])
			piece.position = _from_feet(hands, girl_depth + 0.35) + Vector3(0.35, 0.42 + sin(_clock * 2.0) * 0.05, 0.0)
			piece.rotation = Vector3(0.0, -yaw, sin(_clock * 0.8) * 0.2)

# ---------------------------------------------------------------------------- turning her

func reset_view() -> void:
	touched = false
	pitch = 0.06
	distance = 5.9
	_speed = 0.0

func _turn_to(angle: float) -> void:
	yaw = wrapf(angle, -PI, PI) if is_modelled() else clampf(angle, -MAX_YAW, MAX_YAW)

func turn_by(pixels: Vector2) -> void:
	touched = true
	_turn_to(yaw + pixels.x * 0.008)
	pitch = clampf(pitch + pixels.y * 0.004, -0.05, MAX_PITCH)

func zoom_by(factor: float) -> void:
	distance = clampf(distance / factor, NEAR, FAR)

## Touches arrive as touches; on a computer the project turns the mouse into one finger.
func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			if event.double_tap:
				reset_view()
			else:
				_fingers[event.index] = event.position
				_speed = 0.0
		else:
			_fingers.erase(event.index)
		accept_event()
	elif event is InputEventScreenDrag and _fingers.has(event.index):
		if _fingers.size() == 1:
			turn_by(event.relative)
			_speed = clampf(event.velocity.x * 0.008, -4.0, 4.0)
		else:
			var before := _spread()
			_fingers[event.index] = event.position
			if before > 1.0:
				zoom_by(_spread() / before)
		_fingers[event.index] = event.position
		accept_event()
	elif event is InputEventMagnifyGesture:
		zoom_by(event.factor)
		accept_event()
	elif event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		zoom_by(1.08 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.08)
		accept_event()

func _spread() -> float:
	var at := _fingers.values()
	return (at[0] as Vector2).distance_to(at[1])
