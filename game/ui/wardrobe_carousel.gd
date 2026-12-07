extends Node
## Five actual reference-derived card strips. The frame stays still while the
## selected category changes with a short, interruptible slide/dissolve.
const ART := preload("res://ui/menu_art.gd")
const FEEDBACK := preload("res://ui/menu_feedback.gd")
const SLOTS := ["hook","spell_glow","halo","wings","trail"]
const NAMES := ["Hook","Spell","Halo","Wings","Trail"]
const CARD_RECTS := [Rect2(438,175,294,397),Rect2(735,223,214,320),Rect2(954,223,220,320),Rect2(1178,223,222,320),Rect2(1408,223,213,320)]
var available := false
var category := 0
var _reference: Control
var _cos: Node
var _textures: Array[Texture2D] = []
var _variants: Array[int] = []
var _variant_position := 0
var _band: Control
var _current: TextureRect
var _previous: TextureRect
var _icon_backing: TextureRect
var _icon: TextureRect
var _name: Label
var _detail: Label
var _state: Label
var _equip: TextureButton
var _hint: Label
var _cards: Array[Button] = []
var _transition: Tween

func configure(reference: Control, cosmetics: Node, back: Callable, collection: Callable, injected: Array[Texture2D] = [], backing: Texture2D = null) -> bool:
	_reference = reference
	_cos = cosmetics
	if not reference.available:
		return false
	for i in 5:
		var texture: Texture2D = injected[i] if injected.size()==5 else ART.texture("wardrobe_carousel_%d" % i)
		if texture==null or Vector2(texture.get_size())!=Vector2(1185,420):
			_textures.clear()
			return false
		_textures.append(texture)
	if backing==null:
		backing = ART.texture("wardrobe_item_backing")
	if backing==null:
		_textures.clear()
		return false
	available = true
	_band = Control.new()
	_band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_band.clip_contents = true
	reference.canvas.add_child(_band)
	_band.position = Vector2(438,170)
	_band.size = Vector2(1185,420)
	_previous = _picture(_band,Rect2(0,0,1185,420),_textures[0])
	_current = _picture(_band,Rect2(0,0,1185,420),_textures[0])
	var glow := ShaderMaterial.new()
	glow.shader = preload("res://ui/wardrobe_carousel.gdshader")
	_current.material = glow
	_previous.hide()
	_icon_backing = _picture(reference.canvas,Rect2(463,285,250,253),backing)
	_icon = _picture(reference.canvas,Rect2(474,295,228,233),null)
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	for i in 5:
		var card := _hit(CARD_RECTS[i],_card_pressed.bind(i))
		card.name = "CarouselCard%d" % i
		_cards.append(card)
	reference.painted_button("Previous category",Rect2(378,357,60,90),_rotate.bind(-1))
	reference.painted_button("Next category",Rect2(1623,352,48,100),_rotate.bind(1))
	reference.painted_button("Back",Rect2(710,826,264,83),back)
	_equip = reference.painted_button("Equip selection",Rect2(1124,651,375,85),_equip_selected)
	_name = reference.text_at(Rect2(467,620,390,42),"",29)
	_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_detail = reference.text_at(Rect2(479,675,365,37),"",23)
	_detail.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_state = reference.text_at(Rect2(1170,667,275,45),"",28)
	_hint = reference.text_at(Rect2(470,721,380,34),"",19)
	var all := _hit(Rect2(924,748,225,47),collection)
	all.name = "AllCosmetics"
	all.text = "All cosmetics"
	all.add_theme_font_override("font",ART.font())
	all.add_theme_font_size_override("font_size",22)
	all.add_theme_color_override("font_color",Color("d5bdcf"))
	all.tooltip_text = "Browse dresses, ribbons, companions and all owned items"
	_cos.equipped_changed.connect(_equipped_changed)
	_cos.collection_changed.connect(_collection_changed)
	reset()
	return true

func _picture(parent: Control, rect: Rect2, texture: Texture2D) -> TextureRect:
	var result := TextureRect.new()
	result.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	result.texture = texture
	parent.add_child(result)
	result.position = rect.position
	result.size = rect.size
	return result

func _hit(rect: Rect2, action: Callable) -> Button:
	var button := Button.new()
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
	for state in ["hover","pressed","focus"]:
		var box := StyleBoxFlat.new()
		box.bg_color = Color(0.94,0.55,0.80,0.025 if state!="pressed" else 0.075)
		box.border_color = Color(0.98,0.71,0.87,0.35 if state!="pressed" else 0.7)
		box.set_border_width_all(1)
		box.set_corner_radius_all(15)
		button.add_theme_stylebox_override(state,box)
	_reference.canvas.add_child(button)
	button.position = rect.position
	button.size = rect.size
	FEEDBACK.attach(button)
	button.pressed.connect(action)
	return button

func reset() -> void:
	if available:
		_select(0,0,false)

func _rotate(direction: int) -> void:
	_select(posmod(category+direction,5),direction,true)

func _card_pressed(offset: int) -> void:
	if offset==0:
		_cycle_variant()
	else:
		_select(posmod(category+offset,5),1,true)

func _select(value: int, direction: int, animate: bool) -> void:
	if _transition!=null and _transition.is_valid():
		_transition.kill()
	var before := _current.texture
	category = clampi(value,0,4)
	_current.texture = _textures[category]
	_previous.texture = before
	_previous.position = Vector2.ZERO
	_current.position = Vector2.ZERO
	_current.modulate.a = 1.0
	_previous.hide()
	_collect_variants(int(_cos.equipped.get(SLOTS[category],-1)))
	_render_details()
	if animate and before!=_current.texture:
		_previous.show()
		_current.position.x = 16.0*direction
		_current.modulate.a = 0.0
		_transition = _current.create_tween().set_parallel(true)
		_transition.tween_property(_current,"position:x",0.0,0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_transition.tween_property(_current,"modulate:a",1.0,0.20).set_trans(Tween.TRANS_SINE)
		_transition.chain().tween_callback(_previous.hide)

func _collect_variants(preferred: int) -> void:
	_variants.clear()
	_variant_position = 0
	if category>=2:
		return
	_variants.append(-1)
	for i in _cos.owned.size():
		var entry: Dictionary = _cos.item(str(_cos.owned[i].id))
		if str(entry.get("slot",""))==SLOTS[category]:
			_variants.append(i)
	_variant_position = maxi(0,_variants.find(preferred))

func selected_index() -> int:
	return _variants[_variant_position] if not _variants.is_empty() else -1

func _cycle_variant() -> void:
	if _variants.size()<2:
		return
	_variant_position = posmod(_variant_position+1,_variants.size())
	_render_details()
	if _icon.visible:
		_icon.modulate.a = 0.35
		_icon.create_tween().tween_property(_icon,"modulate:a",1.0,0.18)

func _equip_selected() -> void:
	if category>=2 or _variants.is_empty():
		return
	var slot: String = SLOTS[category]
	var index := selected_index()
	if index<0:
		_cos.unequip(slot)
	else:
		_cos.equip(index)
	_render_details()

func _equipped_changed(slot: String) -> void:
	if available and slot==SLOTS[category]:
		_render_details()

func _collection_changed() -> void:
	if available:
		var before := selected_index()
		_collect_variants(before)
		_render_details()

func _render_details() -> void:
	_icon.hide()
	_icon_backing.hide()
	_icon.modulate = Color.WHITE
	for i in 5:
		_cards[i].tooltip_text = NAMES[posmod(category+i,5)] if i>0 else "Tap to browse owned "+NAMES[category]+" variants"
	if category>=2:
		_name.text = NAMES[category]
		_detail.text = "Not available yet"
		_state.text = "Unavailable"
		_hint.text = ""
		_equip.disabled = true
		return
	var index := selected_index()
	var equipped_index := int(_cos.equipped.get(SLOTS[category],-1))
	_equip.disabled = index==equipped_index
	_state.text = "✓  Equipped" if index==equipped_index else "Equip"
	_hint.text = "Tap card · %d / %d" % [_variant_position+1,_variants.size()] if _variants.size()>1 else ""
	if index<0:
		_name.text = "Rose Hook" if category==0 else "Moonlight Spell"
		_detail.text = "Default"
		return
	var instance: Dictionary = _cos.owned[index]
	var entry: Dictionary = _cos.item(str(instance.id))
	_name.text = str(entry.get("name","Cosmetic"))
	var tint_index := int(instance.get("tint",0))
	_detail.text = str(entry.tints[tint_index][0])
	var texture: Texture2D
	if category==0 and str(entry.id)==_cos.SECRET_HOOK:
		texture = _cos.secret_hook_texture()
	elif category==0:
		var path: String = _cos.HOOK_HEAD_PATHS[clampi(tint_index,0,_cos.HOOK_HEAD_PATHS.size()-1)]
		if ResourceLoader.exists(path):
			texture = load(path) as Texture2D
	else:
		var path := "res://art/parlour/%s.png" % entry.id
		if ResourceLoader.exists(path):
			texture = load(path) as Texture2D
			_icon.modulate = Color(str(entry.tints[tint_index][1]))
	if texture!=null:
		_icon.texture = texture
		_icon_backing.show()
		_icon.show()
