extends Node2D
## A Memory Chest: drops out of a moonlit shimmer, lands with a thump and waits, closed and faintly
## glowing, until it is opened. Its origin is the middle of its base. It never touches the puzzle:
## no collision, nothing to carry, nothing on the plates.
## Opening it: it crouches and knocks, and with every knock the light in the seam climbs one rarity
## until it stops at its own. Then the lid is thrown back. The rarer, the longer the breath and the
## bigger the release.
signal landed
signal released(tier: int)         ## the moment the lid flies open
signal opened                      ## it has been enjoyed for long enough: show what was in it
const BODY := preload("res://art/memory_chest/body.png")
const LID := preload("res://art/memory_chest/lid.png")
const GLOW := preload("res://art/effects/moon_glow.tres")
const RARITY := preload("res://effects/rarity.gd")
const AUDIO := preload("res://effects/chest_audio.gd")
const WIDE := 66.0                 ## width in the world; she is about a hundred tall
const UNIT := WIDE / 356.0         ## both paintings are 356 across
const MOUTH := -166.0              ## the edge of the box, in the painting
const DROP_FROM := 200.0
const FALL := 0.40
const HOLD := [0.34, 0.44, 0.62, 0.84, 1.10]   ## as in tools/audio/make_chest.py
const REST := [0.34, 0.38, 0.42, 0.48, 0.55]   ## from the release to the card
const PIECES := [5, 10, 18, 28, 42]
const SPARKS := [0, 5, 9, 16, 26]
const SKIP_AFTER := 0.10           ## the press that opens it does not also hurry it
var tint := Color("f3c7e0")
var tier := 0
var glowing := tint               ## its light right now: it climbs the rarities while it knocks
var clock := 0.0
var _landed := false
var _open_at := -1.0
var _release_at := -1.0
var _shown := false
var _leaving := false
var _knocks := 0
var _shadow: Sprite2D
var _halo: Sprite2D
var _box: Node2D
var _back: Sprite2D
var _inside: Sprite2D
var _body: Sprite2D
var _lid: Sprite2D
var _seam: Sprite2D
var _rays: Sprite2D
var _motes: CPUParticles2D
var _hum: AudioStreamPlayer

func _ready() -> void:
	z_index = 10
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_shadow = _glow(self, false)
	_halo = _glow(self, true)
	_box = Node2D.new()
	add_child(_box)
	# Behind the lid: the far wall of the box, which is its own front in the dark.
	_back = _painting(BODY)
	_back.self_modulate = Color(0.20, 0.13, 0.24)
	_inside = _glow(_box, true)
	_body = _painting(BODY)
	_body.position.y = -89.0
	_lid = _painting(LID)
	_seam = _glow(_box, true)
	_rays = _glow(_box, true)
	_rays.position.y = MOUTH
	_rays.hide()
	_motes = RARITY.pieces(0, 7, true)
	_motes.one_shot = false
	_motes.explosiveness = 0.0
	_motes.lifetime = 2.6
	_motes.position.y = -WIDE * 0.35
	_motes.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_motes.emission_rect_extents = Vector2(WIDE * 0.55, WIDE * 0.2)
	_motes.gravity = Vector2(0, -9)
	_motes.initial_velocity_max = 7.0
	_motes.scale_amount_min = 0.05
	_motes.scale_amount_max = 0.10
	_motes.emitting = true
	add_child(_motes)
	_cue("throw")
	_pose()

func _glow(into: Node, light: bool) -> Sprite2D:
	var out := Sprite2D.new()
	out.texture = GLOW
	out.self_modulate.a = 0.0
	if light:
		var add := CanvasItemMaterial.new()
		add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		out.material = add
	into.add_child(out)
	return out

func _painting(picture: Texture2D) -> Sprite2D:
	var out := Sprite2D.new()
	out.texture = picture
	_box.add_child(out)
	return out

static func _extent(glow: Sprite2D, size: Vector2, color: Color, alpha: float) -> void:
	glow.scale = size / 128.0
	glow.self_modulate = Color(color, clampf(alpha, 0.0, 1.0))

func open(color: Color, rarity: int = 0) -> void:
	if _open_at >= 0.0 or not _landed:
		return
	tier = clampi(rarity, 0, 4)
	tint = color
	_open_at = clock
	_release_at = clock + HOLD[tier]
	AUDIO.play(get_tree(), "latch")
	_hum = AUDIO.play(get_tree(), "gather", tier)

## Another tap while it opens: straight to the release, and after that straight to the find.
func hurry() -> void:
	if _open_at < 0.0 or _shown or clock < _open_at + SKIP_AFTER:
		return
	if clock < _release_at:
		_release_at = clock
	else:
		_show()

## 0 to 1 while it holds its breath, and 0 again once it has let go.
func gathered() -> float:
	return clampf((clock - _open_at) / HOLD[tier], 0.0, 1.0) if _open_at >= 0.0 and not _rays.visible else 0.0

## Seconds since the lid flew open, below 0 before that.
func since_release() -> float:
	return clock - _release_at if _rays.visible else -1.0

func is_open() -> bool:
	return _shown

func is_opening() -> bool:
	return _open_at >= 0.0 and not _shown

func leave() -> void:
	if _leaving:
		return
	_leaving = true
	var fade := create_tween()
	fade.tween_property(self, "modulate:a", 0.0, 0.30)
	fade.tween_callback(queue_free)

## In a room it is heard from where it stands; in the Parlour there is no room to hear it in.
func _cue(kind: String) -> void:
	if get_parent() is Room:
		GameplayFeedback.play_at(self, kind, global_position + Vector2(0, -20))
	else:
		GameplayFeedback.play_over(get_tree(), kind)

func _release() -> void:
	if is_instance_valid(_hum):
		_hum.stop()
		_hum.queue_free()
	AUDIO.play(get_tree(), "open", tier)
	AUDIO.play(get_tree(), "hinge")
	_rays.material = RARITY.light(tier, tint, 1.0)
	_rays.self_modulate = Color.WHITE
	_rays.scale = Vector2.ONE * WIDE * (4.0 + 1.9 * tier) / UNIT / 128.0
	_rays.show()
	var force := 1.0 + 0.22 * tier
	_throw(RARITY.pieces(tier, PIECES[tier], false), 0.13 + 0.018 * tier, force)
	if SPARKS[tier] > 0:
		_throw(RARITY.pieces(tier, SPARKS[tier], true), 0.15 + 0.02 * tier, force * 1.25)
	# The floor feels it: dust rolls out from under the box.
	var dust := RARITY.pieces(0, 8 + 5 * tier, false)
	dust.color = Color(0.78, 0.68, 0.84, 0.35)
	dust.position = Vector2(0, -3)
	dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	dust.emission_rect_extents = Vector2(WIDE * 0.45, 1)
	dust.lifetime = 0.55 + 0.06 * tier
	# Pushed outwards from the middle, which along a flat line means to both sides.
	dust.radial_accel_min = 130.0 + 50.0 * tier
	dust.radial_accel_max = 260.0 + 110.0 * tier
	dust.gravity = Vector2(0, -14)
	dust.scale_amount_min = 0.18
	dust.scale_amount_max = 0.34 + 0.04 * tier
	add_child(dust)
	dust.emitting = true
	released.emit(tier)

func _throw(burst: CPUParticles2D, large: float, force: float) -> void:
	burst.position = Vector2(0, MOUTH * UNIT)
	burst.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	burst.emission_rect_extents = Vector2(WIDE * 0.36, 2)
	burst.lifetime = 1.0 + 0.22 * tier
	burst.spread = 34.0 + 5.0 * tier
	burst.initial_velocity_min = 130.0 * force
	burst.initial_velocity_max = 400.0 * force
	burst.damping_min = 170.0
	burst.damping_max = 300.0
	burst.gravity = Vector2(0, 95)
	burst.angular_velocity_min = -220.0
	burst.angular_velocity_max = 220.0
	burst.scale_amount_min = large * 0.6
	burst.scale_amount_max = large * 1.25
	add_child(burst)
	burst.emitting = true

func _show() -> void:
	_shown = true
	opened.emit()

func _process(delta: float) -> void:
	clock += delta
	if not _landed and clock >= FALL:
		_landed = true
		_cue("crate")
		landed.emit()
	if _open_at >= 0.0:
		if not _rays.visible and clock >= _release_at:
			_release_at = clock
			_release()
		if not _shown and _rays.visible and clock >= _release_at + REST[tier]:
			_show()
	_pose()

func _pose() -> void:
	var fall := clampf(clock / FALL, 0.0, 1.0)
	var up := (1.0 - fall * fall) * DROP_FROM
	var since := clock - FALL
	if since > 0.0 and since < 0.18:
		up = sin(since / 0.18 * PI) * 5.0              # one small bounce, and the squash of something heavy
	var squash := 0.0 if since < 0.0 else exp(-since * 13.0) * cos(since * 34.0) * 0.12
	var turn := 0.0
	var lift := 0.0
	var tilt := 0.0
	var swell := 0.0                                   # the light that leaks while it holds its breath
	var flare := 0.0                                   # the first moment after the release
	var color := tint
	if _open_at >= 0.0 and not _rays.visible:
		var u := clampf((clock - _open_at) / HOLD[tier], 0.0, 1.0)
		# It knocks once more for every step of rarity (the sound knocks at the same moments).
		var beat: float = (u * HOLD[tier] - 0.04) / maxf(0.06, HOLD[tier] - 0.16) * float(tier + 1)
		var step := clampi(floori(beat), 0, tier)
		var knock := exp(-maxf(0.0, fposmod(beat, 1.0)) * 5.0) if beat >= 0.0 else 0.0
		color = Cosmetics.TIER_COLORS[step]
		squash += (0.10 + 0.02 * tier) * u * u + 0.05 * knock   # pressed down by what is inside
		turn = knock * 0.030 * (1.0 if step % 2 == 0 else -1.0) + sin(clock * 75.0) * 0.010 * u * tier * 0.5
		lift = 0.07 * knock * (0.5 + 0.5 * u)
		swell = u * (0.45 + 0.14 * tier) + 0.25 * knock
	elif _rays.visible:
		var v := clock - _release_at
		flare = exp(-v * (5.5 - 0.6 * tier))
		lift = 1.0 - exp(-10.0 * v) * cos(15.0 * v)    # thrown back, rocks once and settles
		tilt = exp(-5.0 * v) * sin(15.0 * v) * 0.06
		squash -= exp(-11.0 * v) * cos(26.0 * v) * (0.13 + 0.025 * tier)
		var hop := 0.20 + 0.02 * tier
		if v < hop:
			up += sin(v / hop * PI) * (2.0 + 2.2 * tier)
		_rays.self_modulate.a = 1.0
		var rays := _rays.material as ShaderMaterial
		rays.set_shader_parameter("shown", minf(v * 9.0, 1.0) * (0.85 + 1.1 * flare))
	glowing = color
	var open_wide := clampf(lift, 0.0, 1.0)
	var near := clampf(1.0 - up / DROP_FROM, 0.15, 1.0)
	_extent(_shadow, Vector2(WIDE * 1.3, 12.0) * (0.55 + 0.45 * near), Color(0.02, 0.0, 0.05), 0.75 * near)
	_shadow.position.y = -1.0
	var breath := 0.5 + 0.5 * sin(clock * 2.3)
	_extent(_halo, Vector2(WIDE * 2.0, WIDE * 1.5) * (1.0 + 0.5 * swell + (0.3 + 0.14 * tier) * open_wide), color, 0.16 + 0.10 * breath + 0.60 * swell + (0.10 + 0.05 * tier) * open_wide + 0.3 * flare)
	_halo.position.y = -WIDE * 0.38 - up
	_box.position.y = -up
	_box.rotation = turn
	_box.scale = Vector2(UNIT * (1.0 + squash), UNIT * (1.0 - squash))
	# Hinged at the back: as it opens the lid climbs and foreshortens.
	var rise := 92.0 * lift
	_back.visible = lift > 0.01
	_back.scale = Vector2(0.94, maxf(0.01, (rise + 16.0) / 178.0))
	_back.position = Vector2(4.0, MOUTH + 10.0 - (rise + 16.0) * 0.5)
	_extent(_inside, Vector2(330.0, 60.0 + rise * 1.3), color.lerp(Color.WHITE, 0.25 + 0.5 * flare), open_wide * (0.55 + 0.08 * tier) + flare)
	_inside.position = Vector2(4.0, MOUTH - rise * 0.30)
	var tall := 1.0 - 0.42 * lift
	_lid.scale = Vector2(1.0, tall)
	_lid.rotation = tilt
	_lid.position.y = MOUTH + 4.0 - 88.0 * lift - 51.0 * tall
	_lid.self_modulate = Color.WHITE.lerp(Color(0.80, 0.72, 0.84), open_wide * 0.6)
	_extent(_seam, Vector2(400.0, 56.0 + 110.0 * swell), color.lerp(Color.WHITE, 0.12), swell * 1.2)
	_seam.position.y = MOUTH + 2.0
