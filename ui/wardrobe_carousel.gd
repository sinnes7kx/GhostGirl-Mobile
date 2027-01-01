extends Node
## Five actual reference-derived card strips. The frame stays still while the
## selected category changes with a short, interruptible slide/dissolve.
const ART := preload("res://ui/menu_art.gd")
const FEEDBACK := preload("res://ui/menu_feedback.gd")
const SLOTS := ["hook","spell_glow","headpiece","wings","trail"]
const NAMES := ["Hook","Spell","Halo","Wings","Trail"]
const CARD_RECTS := [Rect2(438,175,294,397),Rect2(735,223,214,320),Rect2(954,223,220,320),Rect2(1178,223,222,320),Rect2(1408,223,213,320)]
@export var category_textures: Array[Texture2D] = []
@export_range(0.0,48.0,1.0) var slide_distance := 16.0
@export_range(0.05,0.6,0.01) var slide_seconds := 0.22
var _current_origin := Vector2.ZERO
var _previous_origin := Vector2.ZERO
const LOCKED := -2   ## a variant of LOCKED-i is entry i of the catalogue, which she does not own yet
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
		var texture: Texture2D = injected[i] if injected.size()==5 else (category_textures[i] if category_textures.size()==5 else ART.texture("wardrobe_carousel_%d" % i))
		if texture==null or Vector2(texture.get_size())!=Vector2(1185,420):
			_textures.clear()
			return false
		_textures.append(texture)
	_band = reference.canvas.get_node("CarouselBand")
	_previous = _band.get_node("Previous")
	_current = _band.get_node("Current")
	_current_origin = _current.position
	_previous_origin = _previous.position
	_previous.texture = _textures[0]
	_current.texture = _textures[0]
	_icon_backing = reference.canvas.get_node("ItemBacking")
	_icon = reference.canvas.get_node("ItemIcon")
	if backing!=null:
		_icon_backing.texture = backing
	if _icon_backing.texture==null:
		_textures.clear()
		return false
	available = true
	var glow := ShaderMaterial.new()
	glow.shader = preload("res://ui/wardrobe_carousel.gdshader")
	_current.material = glow
	_previous.hide()
	for i in 5:
		var card := _hit("CarouselCard%d" % i,_card_pressed.bind(i))
		_cards.append(card)
	for spec in [["Previous category",Rect2(378,357,60,90),_rotate.bind(-1)],["Next category",Rect2(1623,352,48,100),_rotate.bind(1)],["Back",Rect2(710,826,264,83),back]]:
		reference.painted_button(spec[0],spec[1],spec[2])
	_equip = reference.painted_button("Equip selection",Rect2(1124,651,375,85),_equip_selected)
	_name = reference.canvas.get_node("ItemName")
	_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_detail = reference.canvas.get_node("ItemDetail")
	_detail.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_state = reference.canvas.get_node("EquipState")
	_hint = reference.canvas.get_node("VariantHint")
	var all := _hit("AllCosmetics",collection)
	all.tooltip_text = "Browse dresses, ribbons, companions and all owned items"
	_cos.equipped_changed.connect(_equipped_changed)
	_cos.collection_changed.connect(_collection_changed)
	reset()
	return true

func _hit(id: String, action: Callable) -> Button:
	var button := _reference.canvas.get_node(id) as Button
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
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
	_previous.position = _previous_origin
	_current.position = _current_origin
	_current.modulate.a = 1.0
	_previous.hide()
	_collect_variants(int(_cos.equipped.get(SLOTS[category],-1)))
	_render_details()
	if animate and before!=_current.texture:
		_previous.show()
		_current.position.x = _current_origin.x+slide_distance*direction
		_current.modulate.a = 0.0
		_transition = _current.create_tween().set_parallel(true)
		_transition.tween_property(_current,"position:x",_current_origin.x,slide_seconds).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_transition.tween_property(_current,"modulate:a",1.0,slide_seconds*0.91).set_trans(Tween.TRANS_SINE)
		_transition.chain().tween_callback(_previous.hide)

func _collect_variants(preferred: int) -> void:
	_variants.clear()
	_variant_position = 0
	_variants.append(-1)
	for i in _cos.owned.size():
		var entry: Dictionary = _cos.item(str(_cos.owned[i].id))
		if str(entry.get("slot",""))==SLOTS[category]:
			_variants.append(i)
	# After her own pieces come those she can still find: to look at, not to wear.
	var held: Array[String] = []
	for instance: Dictionary in _cos.owned:
		held.append(str(instance.id))
	for i in _cos.CATALOG.size():
		var entry: Dictionary = _cos.CATALOG[i]
		if entry.slot==SLOTS[category] and str(entry.id) not in held and not entry.get("secret",false) and not entry.get("preview_only",false) and _cos.cosmetic_art_available(str(entry.id)):
			_variants.append(LOCKED-i)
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
		_icon.create_tween().tween_property(_icon,"modulate:a",0.85 if selected_index()<=LOCKED else 1.0,0.18)

func _equip_selected() -> void:
	if _variants.is_empty():
		return
	var slot: String = SLOTS[category]
	var index := selected_index()
	if index<=LOCKED:
		return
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
		_cards[i].tooltip_text = NAMES[posmod(category+i,5)] if i>0 else "Tap to browse "+NAMES[category]+" variants"
	var index := selected_index()
	var equipped_index := int(_cos.equipped.get(SLOTS[category],-1))
	var locked := index<=LOCKED
	_equip.disabled = index==equipped_index or locked
	_equip.tooltip_text = ""
	_state.text = "Not found yet" if locked else ("✓  Equipped" if index==equipped_index else "Equip")
	_hint.text = "Tap card · %d / %d" % [_variant_position+1,_variants.size()] if _variants.size()>1 else ""
	if index==-1:
		_name.text = ["Rose Hook","Moonlight Spell","No headpiece","No wings","No trail"][category]
		_detail.text = "Default"
		# Default artwork already lives in the selected carousel strip.
		return
	var instance: Dictionary = {"id":_cos.CATALOG[LOCKED-index].id,"tint":0} if locked else _cos.owned[index]
	var entry: Dictionary = _cos.item(str(instance.id))
	_name.text = str(entry.get("name","Cosmetic"))
	var tint_index := int(instance.get("tint",0))
	_detail.text = str(entry.tints[tint_index][0])
	if locked:
		_equip.tooltip_text = _cos.unlock_requirement(entry)
		_detail.text = "%s · %s" % [_cos.TIER_NAMES[int(entry.tier)],"earned in play" if entry.get("reward_only",false) or entry.has("requirement") else "Memory Chest"]
	if not _cos.cosmetic_art_available(str(entry.id)):
		_detail.text = "Artwork not installed"
		return
	# Framed inventory cards belong in the collection list, not this slot.
	var texture: Texture2D = _cos.hook_texture_for(instance) if category==0 else _cos.wearable_texture(str(entry.id))
	if category>=2:
		texture = _cos.wardrobe_icon(str(entry.id)) # the same size for all, and a trail with its pieces in the air
	if category!=0 or _cos.painted_hook(str(entry.id)):
		_icon.modulate = Color(str(entry.tints[tint_index][1]))
	if locked:
		_icon.modulate.a = 0.85
	if texture!=null:
		_icon.texture = texture
		_icon.material = preload("res://effects/drifting_piece.gd").paint(_cos.drift(str(entry.id)))
		_icon_backing.show()
		_icon.show()
