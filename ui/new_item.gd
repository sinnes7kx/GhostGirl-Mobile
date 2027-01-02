extends Control
## "New item": the room dims, a rose-gold light opens and Ghost Girl turns up in it wearing
## what she has just earned. Wear it at once, or keep it for later. A piece out of a Memory Chest
## comes with itself as `given`: shown in its own colour, and honest about being a second copy.
const ATLASES := preload("res://player/animation_atlases.gd")
const ART := preload("res://ui/menu_art.gd")
const GOTHIC := preload("res://ui/gothic_theme.gd")
const GLOW := preload("res://art/effects/moon_glow.tres")
const RARITY := preload("res://effects/rarity.gd")
const PAINTED := preload("res://art/painted_texture_source.gd")
signal closed
var item_id := ""
var note := ""
var given: Dictionary = {}
var _clock := 0.0
var _flow := 0.0
var _girl: AnimatedSprite2D
var _piece: TextureRect           ## hooks, halos, wings and the like are shown beside her
var _light: Control
var _rarity := -1                 ## of a piece out of a chest
var _storm: ColorRect             ## the whole screen the moment it appears
var _confetti: Array[MultiMeshInstance2D] = []
const STORM := preload("res://effects/find_storm.gdshader")
const AUDIO := preload("res://effects/chest_audio.gd")
const LEVEL := [0.12, 0.32, 0.58, 0.82, 1.0]
const PIECES := [14, 36, 90, 140, 210]
const LEAD := [0.0, 0.0, 0.0, 0.26, 0.48]     ## the dark breath before the blow
var _lead := 0.0
var _emblem: TextureRect          ## a great painted sign behind her, for the two rarest
var _petals: Control
var _done := false
var _words: Array[Label] = []
var _float := 1.0:                ## 1 before she has come down to where she stands
	set(value):
		_float = value
		_place()
var _gone := 0.0                  ## 0..1 while petals carry her off
var wear_button: Button
var keep_button: Button

func _init(id: String = "", how: String = "", instance: Dictionary = {}) -> void:
	item_id = id
	given = instance
	note = how
	name = "NewItem"
	process_mode = Node.PROCESS_MODE_ALWAYS

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color("0d0716", 0.80)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	if not given.is_empty():
		_rarity = int(given.tier)
		_lead = LEAD[_rarity]
		_storm = ColorRect.new()
		_storm.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_storm.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sky := ShaderMaterial.new()
		sky.shader = STORM
		sky.set_shader_parameter("veil", RARITY.VEIL)
		sky.set_shader_parameter("tint", Cosmetics.TIER_COLORS[_rarity])
		sky.set_shader_parameter("deep", RARITY.DEEP[_rarity])
		sky.set_shader_parameter("level", LEVEL[_rarity])
		sky.set_shader_parameter("grand", RARITY.GRAND[_rarity])
		sky.set_shader_parameter("middle", Vector2(0.5, 0.47))
		_storm.material = sky
		add_child(_storm)
		var rays := TextureRect.new()
		rays.texture = GLOW               # only a quad for the shader
		rays.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rays.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rays.material = RARITY.light(_rarity, Cosmetics.TIER_COLORS[_rarity], 0.0)
		_light = rays
		add_child(_light)
		if RARITY.EMBLEMS.has(_rarity):
			_emblem = TextureRect.new()
			_emblem.texture = load(RARITY.EMBLEMS[_rarity][0])
			_emblem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			_emblem.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_emblem.modulate.a = 0.0
			add_child(_emblem)
		_throw_confetti(0.62, false, Vector2(0.0, 0.55))      # behind her
	else:
		_light = _layer(_draw_light)
	var look := Cosmetics.item(item_id)
	_girl = AnimatedSprite2D.new()
	_girl.sprite_frames = ATLASES.build()
	add_child(_girl)
	ATLASES.select(_girl, "hook_idle", 1)
	ATLASES.wear(_girl, _clothes(look))
	if not str(look.get("slot", "")) in ["dress", "hairstyle", "shoes"]:
		var mine := _instance()
		_piece = TextureRect.new()
		_piece.texture = Cosmetics.hook_texture_for(mine) if str(look.get("slot", "")) == "hook" else Cosmetics.single_texture(item_id)
		_piece.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_piece.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_piece.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_piece.self_modulate = Cosmetics.look_tint(mine)
		_piece.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		if _rarity >= 0:
			_piece.material = RARITY.shine(_rarity, Cosmetics.TIER_COLORS[_rarity], Cosmetics.shine(item_id))
		_piece.modulate.a = 0.0
		add_child(_piece)
	if _rarity >= 0:
		_throw_confetti(0.20, false, Vector2(0.55, 1.0))      # and in front, close by
		_throw_confetti(0.18, true, Vector2(0.15, 0.75))
		if RARITY.GRAND[_rarity] >= 0.5:
			# A second volley, out of the two lower corners.
			for side: float in [0.0, 1.0]:
				_throw_confetti(0.28 * RARITY.GRAND[_rarity], side > 0.5, Vector2(0.2, 0.95), 0.42, Vector2(side * 1.1 - 0.05, 1.05), Vector2(0.75 - 1.5 * side, -1.25))
	else:
		_petals = _layer(_draw_petals)
	var twice := bool(given.get("duplicate", false))
	_text("Found again" if twice else "New item", 46, Color("ffe3cf"), 0.075, true)
	_text(str(look.get("name", "")), 34, Color("f3d9ef") if given.is_empty() else Cosmetics.TIER_COLORS[int(given.tier)].lerp(Color.WHITE, 0.25), 0.735, true)
	_text(note, 19, Color("c9b9d8"), 0.805, false)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 26)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(row)
	row.anchor_right = 1.0
	row.anchor_top = 0.875
	row.anchor_bottom = 0.875
	row.offset_bottom = 56.0
	wear_button = _button("Wear it", row)
	keep_button = _button("Continue" if twice else "Keep for later", row)
	wear_button.pressed.connect(_choose.bind(true))
	keep_button.pressed.connect(_choose.bind(false))
	wear_button.visible = not twice
	(keep_button if twice else wear_button).grab_focus()
	resized.connect(_place)
	_place()
	# One thing after another: the dark, the light, the girl, her name, the choice.
	modulate.a = 0.0
	row.modulate.a = 0.0
	_girl.modulate.a = 0.0
	var enter := create_tween().set_parallel()
	enter.tween_property(self, "modulate:a", 1.0, 0.25 if _rarity < 0 else 0.07)
	enter.tween_property(_girl, "modulate:a", 1.0, 0.45).set_delay(_lead + 0.30)
	if _piece != null:
		enter.tween_property(_piece, "modulate:a", 1.0, 0.45).set_delay(_lead + 0.60)
	enter.tween_property(self, "_float", 0.0, 0.85).set_delay(_lead + 0.30).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for i in _words.size():
		_words[i].modulate.a = 0.0
		enter.tween_property(_words[i], "modulate:a", 1.0, 0.40).set_delay(_lead + [0.20, 0.75, 0.95][i])
	enter.tween_property(row, "modulate:a", 1.0, 0.35).set_delay(_lead + 1.15)
	if _rarity >= 0:
		# The blow is heard when it is seen.
		enter.tween_callback(func() -> void: AUDIO.play(get_tree(), "reveal", _rarity)).set_delay(_lead)
	else:
		GameplayFeedback.play_over(get_tree(), "record")

func _throw_confetti(share: float, sparks: bool, near: Vector2, delay: float = 0.0, source: Vector2 = Vector2(0.5, 0.47), aim: Vector2 = Vector2(0, -0.45)) -> void:
	var some := RARITY.confetti(_rarity, ceili(PIECES[_rarity] * share), sparks, near)
	some.set_meta("delay", delay)
	some.set_meta("source", source)
	(some.material as ShaderMaterial).set_shader_parameter("aim", aim)
	(some.material as ShaderMaterial).set_shader_parameter("cone", 1.0 if delay <= 0.0 else 0.45)
	add_child(some)
	_confetti.append(some)

## The great moment: everything here is moved by shaders and only told the time.
func _blow(delta: float) -> void:
	var grand: float = RARITY.GRAND[_rarity]
	var since := _clock - _lead
	if _emblem != null:
		# It slams in from close by, rocks back and then only turns, slowly.
		var s := maxf(since, 0.0)
		_emblem.scale = Vector2.ONE * (1.0 + (1.9 * exp(-s * 9.0) - 0.10 * exp(-s * 4.0) * sin(s * 13.0)))
		_emblem.rotation = (0.05 * _clock + 0.5 * (1.0 - exp(-s * 3.0))) * (1.0 if _rarity == 4 else 0.25)
		_emblem.modulate.a = smoothstep(0.0, 0.10, since) * lerpf(0.26, 0.90, exp(-s * 1.6)) * (1.0 - _gone)
	for some in _confetti:
		var air := some.material as ShaderMaterial
		air.set_shader_parameter("age", since - float(some.get_meta("delay")) - 0.24 * grand * smoothstep(0.12, 0.70, since))   # time itself slows while it hangs
		air.set_shader_parameter("gone", _gone)
		air.set_shader_parameter("screen", size)
		air.set_shader_parameter("source", size * (some.get_meta("source") as Vector2))
	if not _storm.visible:
		return
	_flow += delta * (0.10 + 0.9 * exp(-since * 2.0) if since >= 0.0 else -1.3)
	var hit: float = 0.0 if since < 0.0 else exp(-since * lerpf(6.0, 4.2, grand)) * (1.0 + 0.8 * grand) * LEVEL[_rarity] * LEVEL[_rarity]
	var sky := _storm.material as ShaderMaterial
	sky.set_shader_parameter("aspect", size.x / maxf(1.0, size.y))
	sky.set_shader_parameter("since", since)
	sky.set_shader_parameter("gather", clampf(_clock / _lead, 0.0, 1.0) if since < 0.0 else 0.0)
	sky.set_shader_parameter("flow", _flow)
	sky.set_shader_parameter("punch", 0.085 * hit)
	sky.set_shader_parameter("shake", Vector2(sin(since * 71.0), cos(since * 93.0)) * hit * 0.010)
	var left := 1.0 - smoothstep(1.4 + 1.2 * grand, 3.2 + 1.4 * grand, since)
	sky.set_shader_parameter("power", left)
	_storm.visible = left > 0.0

## The piece she has just been given: the newest of its kind.
func _instance() -> Dictionary:
	if not given.is_empty():
		return given
	for i in range(Cosmetics.owned.size() - 1, -1, -1):
		if Cosmetics.owned[i].id == item_id:
			return Cosmetics.owned[i]
	return {"id": item_id, "tint": 0}

func _clothes(look: Dictionary) -> Dictionary:
	var slot := str(look.get("slot", ""))
	if slot not in Cosmetics.FITTED_SLOTS:
		return Cosmetics.clothes_for(Cosmetics.equipped_look())
	# On the figure she is now, or on the one it was made for.
	var worn := {slot: _instance(), "skin": Cosmetics.skin}
	for figure: Dictionary in Cosmetics.SKINS:
		if not Cosmetics.fits(item_id, worn):
			worn.skin = figure.id
	var clothes := Cosmetics.clothes_for(worn)
	if look.has("outfit"):
		clothes.color = Color.WHITE
	return clothes

func _layer(paint: Callable) -> Control:
	var layer := Control.new()
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD if paint == _draw_light else CanvasItemMaterial.BLEND_MODE_MIX
	layer.material = add
	layer.draw.connect(paint)
	add_child(layer)
	return layer

func _text(value: String, size_px: int, ink: Color, height: float, italic: bool) -> void:
	var label := Label.new()
	label.text = value
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", ART.font(italic))
	label.add_theme_font_size_override("font_size", size_px)
	label.add_theme_color_override("font_color", ink)
	label.add_theme_color_override("font_shadow_color", Color("1b1026"))
	label.add_theme_constant_override("shadow_offset_y", 2)
	add_child(label)
	_words.append(label)
	label.anchor_right = 1.0
	label.anchor_top = height
	label.anchor_bottom = height

func _button(value: String, row: Container) -> Button:
	var button := Button.new()
	button.text = value
	button.custom_minimum_size = Vector2(220, 54)
	button.add_theme_font_override("font", ART.font(false))
	button.add_theme_font_size_override("font_size", 22)
	GOTHIC.apply_button(button)
	row.add_child(button)
	return button

func _place() -> void:
	if _girl == null:
		return
	# Her feet stand at two thirds of the screen; she is as tall as half of it.
	var tall := size.y * 0.50
	_girl.scale = Vector2.ONE * tall / 250.0
	_girl.position = Vector2(size.x * 0.5, size.y * (0.71 - 0.10 * _float))
	if _rarity >= 0:
		_light.size = Vector2.ONE * size.y * [0.9, 1.15, 1.6, 2.1, 2.5][_rarity]
		_light.position = Vector2(size.x * 0.5, size.y * 0.47) - _light.size * 0.5
		if _emblem != null:
			_emblem.size = Vector2.ONE * size.y * float(RARITY.EMBLEMS[_rarity][2])
			_emblem.pivot_offset = _emblem.size * (RARITY.EMBLEMS[_rarity][1] as Vector2)
			_emblem.position = Vector2(size.x * 0.5, size.y * 0.47) - _emblem.pivot_offset
	if _piece != null:
		_girl.position.x -= size.y * 0.17
		_piece.size = Vector2.ONE * size.y * 0.30
		_piece.position = Vector2(size.x * 0.5 + size.y * 0.17, size.y * (0.47 - 0.10 * _float)) - _piece.size * 0.5

func _choose(wear: bool) -> void:
	if _done:
		return
	_done = true
	if wear:
		for i in range(Cosmetics.owned.size() - 1, -1, -1):
			if Cosmetics.owned[i].id == item_id:
				Cosmetics.equip(i)
				break
	var leave := create_tween()
	leave.set_parallel()
	leave.tween_property(self, "_gone", 1.0, 0.60).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	leave.tween_property(self, "_float", 1.1, 0.60).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	leave.tween_property(_girl, "modulate:a", 0.0, 0.35).set_delay(0.12)
	if _piece != null:
		leave.tween_property(_piece, "modulate:a", 0.0, 0.35).set_delay(0.12)
	leave.tween_property(self, "modulate:a", 0.0, 0.30).set_delay(0.38)
	leave.set_parallel(false)
	leave.tween_callback(func() -> void:
		closed.emit()
		queue_free())

func _process(delta: float) -> void:
	_clock += delta
	if _piece != null:
		_piece.pivot_offset = _piece.size * 0.5
		_piece.rotation = sin(_clock * 1.1) * 0.05
		if _rarity >= 0:
			# A rare piece lands with weight.
			var s := maxf(0.0, _clock - _lead - 0.30)
			_piece.scale = Vector2.ONE * (1.0 + RARITY.GRAND[_rarity] * (1.3 * exp(-s * 8.0) - 0.12 * exp(-s * 4.0) * sin(s * 14.0)))
	if _rarity >= 0:
		(_light.material as ShaderMaterial).set_shader_parameter("shown", (1.0 - exp(-maxf(0.0, _clock - _lead) * 5.0)) * (1.0 + 0.9 * exp(-maxf(0.0, _clock - _lead) * 2.2)))
		_blow(delta)
	else:
		_light.queue_redraw()
		_petals.queue_redraw()

func _draw_light() -> void:
	var opened := 1.0 - pow(1.0 - clampf(_clock / 0.7, 0.0, 1.0), 3.0)
	var middle := Vector2(size.x * 0.5, size.y * 0.47)
	var reach := size.y * 0.52 * opened
	for i in (14 if reach > 4.0 else 0):
		var angle := float(i) * TAU / 14.0 + _clock * 0.10
		var half := 0.055 + 0.03 * sin(float(i) * 2.1 + _clock * 0.7)
		var ray := reach * (0.85 + 0.25 * sin(float(i) * 1.7 + _clock * 0.5))
		_light.draw_polygon(PackedVector2Array([middle, middle + Vector2.from_angle(angle - half) * ray, middle + Vector2.from_angle(angle + half) * ray]), PackedColorArray([Color(1.0, 0.80, 0.78, 0.26), Color(0.9, 0.6, 0.9, 0), Color(0.9, 0.6, 0.9, 0)]))
	var glow := Vector2.ONE * size.y * 1.05 * opened
	_light.draw_texture_rect(GLOW, Rect2(middle - glow * 0.5, glow), false, Color(0.86, 0.62, 0.92, 0.50))
	var floor_glow := Vector2(size.y * 0.62, size.y * 0.10) * opened
	_light.draw_texture_rect(GLOW, Rect2(Vector2(middle.x, size.y * 0.71) - floor_glow * 0.5, floor_glow), false, Color(1.0, 0.84, 0.80, 0.75))
	_light.draw_arc(middle, reach * 0.80, 0.0, TAU, 96, Color(1.0, 0.82, 0.74, 0.35), 1.5, true)
	_light.draw_arc(middle, reach * 0.83, 0.0, TAU, 96, Color(1.0, 0.82, 0.74, 0.14), 4.0, true)

func _draw_petals() -> void:
	var petal := PAINTED.particle("trail_rose_petals")
	if petal == null:
		return
	var dims := petal.get_size()
	for i in 22:
		var u := fposmod(_clock * (0.075 + 0.035 * sin(float(i) * 3.3)) + float(i) * 0.618, 1.0)
		var at := Vector2(size.x * (0.5 + 0.36 * sin(float(i) * 12.99)) + sin(_clock * 1.1 + float(i)) * 34.0, size.y * (u * 1.1 - 0.05))
		if _gone > 0.0:
			# They gather around her and carry her off in a spiral.
			var whirl := float(i) * 0.9 + _gone * 7.0
			at = at.lerp(Vector2(size.x * 0.5, size.y * (0.47 - 0.5 * _gone * _gone)) + Vector2(cos(whirl) * 0.7, sin(whirl)) * size.y * 0.22, smoothstep(0.0, 0.5, _gone))
		var extent := dims / maxf(dims.x, dims.y) * (12.0 + 9.0 * absf(sin(float(i) * 7.7)))
		_petals.draw_set_transform(at, _clock * (0.6 + 0.4 * sin(float(i))) + float(i), Vector2(1.0, 0.45 + 0.55 * absf(sin(_clock * 1.3 + float(i)))))
		_petals.draw_texture_rect(petal, Rect2(-extent * 0.5, extent), false, Color(1, 1, 1, 0.85 * maxf(sin(u * PI), _gone)))
	_petals.draw_set_transform(Vector2.ZERO)
