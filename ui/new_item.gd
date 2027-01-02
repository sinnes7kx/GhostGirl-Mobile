extends Control
## "New item": the room dims, a rose-gold light opens and Ghost Girl turns up in it wearing
## what she has just earned. Wear it at once, or keep it for later. A piece out of a Memory Chest
## comes with itself as `given`: shown in its own colour, and honest about being a second copy.
const ATLASES := preload("res://player/animation_atlases.gd")
const ART := preload("res://ui/menu_art.gd")
const GOTHIC := preload("res://ui/gothic_theme.gd")
const GLOW := preload("res://art/effects/moon_glow.tres")
const PAINTED := preload("res://art/painted_texture_source.gd")
signal closed
var item_id := ""
var note := ""
var given: Dictionary = {}
var _clock := 0.0
var _girl: AnimatedSprite2D
var _piece: TextureRect           ## hooks, halos, wings and the like are shown beside her
var _light: Control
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
		_piece.modulate.a = 0.0
		add_child(_piece)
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
	enter.tween_property(self, "modulate:a", 1.0, 0.25)
	enter.tween_property(_girl, "modulate:a", 1.0, 0.45).set_delay(0.30)
	if _piece != null:
		enter.tween_property(_piece, "modulate:a", 1.0, 0.45).set_delay(0.60)
	enter.tween_property(self, "_float", 0.0, 0.85).set_delay(0.30).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for i in _words.size():
		_words[i].modulate.a = 0.0
		enter.tween_property(_words[i], "modulate:a", 1.0, 0.40).set_delay([0.20, 0.75, 0.95][i])
	enter.tween_property(row, "modulate:a", 1.0, 0.35).set_delay(1.15)
	GameplayFeedback.play_over(get_tree(), "record")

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
