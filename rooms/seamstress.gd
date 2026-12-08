extends Control
## Quiet inter-wing hub. Preview is local; it never grants ownership or mutates gameplay.
const ROOM_ART := "res://art/parlour/attic.jpg"
const BACKDROP_FIT := preload("res://effects/backdrop_fit.gd")
const FRAME := Vector2(128, 110)
const PLANNED_PRICES := {"gg_dress_moth_wing": "€1.99"}
const GOLD := Color("c4a27e")
const BONE := Color("e8dfe8")
var _cos: Node
var _store: Node
var _art: Texture2D
var _ghost: Sprite2D
var _reflection: Sprite2D
var _shop: ColorRect
var _collection_canvas: Control
var _collection_tabs: HBoxContainer
var _filter_buttons: Dictionary = {}
var _collection_back: Button
var _preview_frame: PanelContainer
var _cards: VBoxContainer
var _status: Label
var _preview: Label
var _font := SystemFont.new()
var _preview_id := ""
var _preview_color := Color.WHITE
var _preview_icon: TextureRect
var _mirror: Control
var _preview_look: Dictionary = {}
var _preview_entry: Dictionary = {}
var _tint_picker: OptionButton
var _browse_looks := false
var _time := 0.0
var _x := 0.44
var _target_x := 0.44
var _walk_frames: Array[AtlasTexture] = []
var _idle_frames: Array[AtlasTexture] = []
var _return_path := "res://rooms/weighed_door.tscn"
var _records: StopwatchRecords
var _record_panel: ColorRect
var _record_rows: VBoxContainer
var _display_pieces: Array[Sprite2D] = []
var _decoration_pieces: Array[Sprite2D] = []
var _display_backing: NinePatchRect

func _ready() -> void:
	_cos = get_node("/root/Cosmetics")
	_store = get_node("/root/Store")
	if not Controls.parlour_return_path.is_empty() and ResourceLoader.exists(Controls.parlour_return_path):
		_return_path = Controls.parlour_return_path
	Controls.parlour_return_path = ""
	var entry_mode := Controls.parlour_entry_mode
	_direct_entry = entry_mode=="wardrobe" or entry_mode=="shop"
	Controls.parlour_entry_mode = ""
	_font = MENU_ART.font()
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	if ResourceLoader.exists(ROOM_ART):
		_art = load(ROOM_ART) as Texture2D
	BACKDROP_FIT.attach($AtticPainting as TextureRect)
	_idle_frames = _frames("idle")
	_walk_frames = _frames("walk")
	_ghost = Sprite2D.new()
	_ghost.texture = _idle_frames[0]
	_ghost.flip_h = true
	add_child(_ghost)
	_reflection = Sprite2D.new()
	_reflection.texture = _idle_frames[0]
	_reflection.modulate = Color(0.8, 0.84, 1.0, 0.28)
	add_child(_reflection)
	_records = StopwatchRecords.new()
	_build_display()
	_build_ui()
	_build_records_panel()
	_refresh_display()
	_cos.collection_changed.connect(_refresh_cards)
	_cos.equipped_changed.connect(func(_slot: String) -> void:
		_reset_preview()
		_refresh_cards.call_deferred())
	_reset_preview()
	resized.connect(func() -> void: _layout_world(); queue_redraw())
	_layout_world()
	if entry_mode == "wardrobe" or entry_mode == "shop":
		_open_shop(entry_mode == "shop")
	elif entry_mode == "records":
		_open_records()

func _frames(anim: String) -> Array[AtlasTexture]:
	var out: Array[AtlasTexture] = []
	var tex: Texture2D = load("res://art/player/%s_right.png" % anim)
	for i in 8:
		var a := AtlasTexture.new()
		a.atlas = tex
		a.region = Rect2(Vector2(i * FRAME.x, 0), FRAME)
		out.append(a)
	return out

func _paint_rect() -> Rect2:
	return BACKDROP_FIT.contained_rect(size,Vector2(_art.get_size()) if _art!=null else Vector2(1280,720))

func _layout_world() -> void:
	var art_rect := _paint_rect()
	var k := maxf(0.25, art_rect.size.y / 720.0)
	_ghost.scale = Vector2.ONE * k * 1.15
	_reflection.scale = Vector2.ONE * k * 0.9
	_ghost.position = art_rect.position + Vector2(art_rect.size.x * _x, art_rect.size.y * 0.775 - 53 * k * 1.15)
	_reflection.position = art_rect.position + Vector2(art_rect.size.x * 0.087, art_rect.size.y * 0.678 - 53 * k * 0.9)
	_layout_display(art_rect)

func _process(delta: float) -> void:
	_time += delta
	# The optional clockwork ornament moves like the nave's background cogs.
	for i in _decoration_pieces.size():
		var piece := _decoration_pieces[i]
		piece.rotation = _time*0.19*(1.0 if i==0 else -1.0) if _records.decoration(i)==2 else 0.0
	if not _shop.visible and not _record_panel.visible and InputMap.has_action("move_left") and InputMap.has_action("move_right"):
		var axis := Input.get_axis("move_left", "move_right")
		if absf(axis) > 0.1:
			_target_x = clampf(_x + axis * 0.35 * delta, 0.08, 0.91)
	var moving := absf(_target_x - _x) > 0.001
	if moving:
		_ghost.flip_h = _target_x < _x
		_x = move_toward(_x, _target_x, delta * 0.20)
	else:
		_ghost.flip_h = _x > 0.15
	var frames := _walk_frames if moving else _idle_frames
	_ghost.texture = frames[int(_time * (12.0 if moving else 8.0)) % 8]
	_reflection.texture = _ghost.texture
	_reflection.flip_h = not _ghost.flip_h
	_ghost.modulate = _preview_color
	_reflection.modulate = Color(_preview_color.r * 0.8, _preview_color.g * 0.84, _preview_color.b, 0.28)
	_layout_world()

func _draw() -> void:
	if _art:
		draw_rect(Rect2(Vector2.ZERO, size), Color("17131c"))
		return
	# Portable fallback while the full painted room is installed separately.
	draw_rect(Rect2(Vector2.ZERO, size), Color("292331"))
	var fitted := _paint_rect()
	var k := fitted.size / Vector2(1280,720)
	draw_set_transform(fitted.position, 0, k)
	for i in 18:
		draw_circle(Vector2(640, 155), 150-i*5, Color(0.60,0.50,0.8,0.025))
	draw_circle(Vector2(640,155),96,Color("847899"))
	draw_arc(Vector2(640,155),99,0,TAU,64,GOLD,5,true)
	draw_line(Vector2(544,155),Vector2(736,155),Color("302636"),7,true)
	draw_line(Vector2(640,59),Vector2(640,251),Color("302636"),7,true)
	draw_polyline(PackedVector2Array([Vector2(0,200),Vector2(640,15),Vector2(1280,200)]),Color("594451"),26,true)
	for y in range(560,720,24):
		draw_rect(Rect2(0,y,1280,24),Color("44323c") if int(y/24)%2==0 else Color("53404a"))
		draw_line(Vector2(0,y),Vector2(1280,y),Color("241d29"),2)
	draw_rect(Rect2(48,180,132,320),Color("6c617f"))
	draw_rect(Rect2(40,170,148,340),GOLD,false,5)
	draw_rect(Rect2(235,220,160,290),Color("493641"))
	draw_rect(Rect2(242,228,70,270),GOLD,false,2)
	draw_rect(Rect2(320,228,68,270),GOLD,false,2)
	draw_rect(Rect2(420,448,118,72),Color("573741"))
	draw_rect(Rect2(420,448,118,72),GOLD,false,3)
	draw_line(Vector2(420,474),Vector2(538,474),GOLD,3)
	draw_line(Vector2(919,230),Vector2(919,520),GOLD,5)
	draw_colored_polygon(PackedVector2Array([Vector2(890,270),Vector2(948,270),Vector2(935,330),Vector2(955,420),Vector2(883,420),Vector2(903,330)]),Color("c3a9a7"))
	draw_line(Vector2(1010,295),Vector2(1240,295),GOLD,5)
	for i in 3:
		var x := 1050.0 + i*75
		draw_colored_polygon(PackedVector2Array([Vector2(x-18,310),Vector2(x+18,310),Vector2(x+12,350),Vector2(x+33,440),Vector2(x-33,440),Vector2(x-12,350)]),Color(["b1a3bf","93768d","c9b8cb"][i]))
	draw_set_transform(Vector2.ZERO)

func _label(value: String, px: int = 18) -> Label:
	var l := Label.new()
	l.text = value
	l.add_theme_font_override("font",MENU_ART.font(px>=27))
	l.add_theme_font_size_override("font_size",px)
	l.add_theme_color_override("font_color",BONE)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l

const GOTHIC := preload("res://ui/gothic_theme.gd")
const MENU_ART := preload("res://ui/menu_art.gd")
var _shop_title: Label
var _shop_tween: Tween
var _records_tween: Tween
const MENU_MOTION := preload("res://ui/menu_motion.gd")
const PETALS := preload("res://ui/menu_petals.gd")
const REFERENCE := preload("res://ui/reference_menu.gd")
const CAROUSEL := preload("res://ui/wardrobe_carousel.gd")
var _carousel: Node
var _wardrobe_reference: Control
var _wardrobe_filter := ""
var _wardrobe_name: Label
var _wardrobe_detail: Label
var _wardrobe_state: Label
var _direct_entry := false

func _style(tint: Color = GOLD) -> StyleBoxTexture:
	var s := GOTHIC.style(GOTHIC.PANEL, 22.0, 22.0, Color.WHITE.lerp(tint, 0.25))
	s.set_content_margin_all(15)
	return s

func _button(value: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = value
	b.custom_minimum_size = Vector2(142,52)
	b.add_theme_font_override("font",_font)
	b.add_theme_font_size_override("font_size",19)
	MENU_ART.style_button(b,_font)
	b.add_theme_font_size_override("font_size",22)
	b.pressed.connect(action)
	return b

func _build_ui() -> void:
	var ui := MarginContainer.new()
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for edge in ["left","right","top","bottom"]:
		ui.add_theme_constant_override("margin_"+edge,18)
	add_child(ui)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(col)
	var header := _label("The Seamstress's Parlour",28)
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(header)
	var sub := _label("I remember what you used to wear.",17)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(sub)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(spacer)
	var nav := HBoxContainer.new()
	nav.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(nav)
	nav.add_child(_button("Mirror",func() -> void: _target_x = 0.19; _reset_preview()))
	nav.add_child(_button("Wardrobe",func() -> void: _open_shop(false)))
	nav.add_child(_button("Stopwatches",_open_records))
	nav.add_child(_button("Seamstress",func() -> void: _open_shop(true)))
	nav.add_child(_button("Leave",func() -> void: Controls.scene_to(_return_path)))
	_shop = ColorRect.new()
	_shop.color = Color("100d17",0.88)
	_shop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_shop)
	# One original painting, one reference coordinate system. Never stretch
	# a portrait frame into a fullscreen dark panel.
	_shop.color = Color("100d17")
	_collection_canvas = Control.new()
	_collection_canvas.name = "CollectionCanvas"
	_collection_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_collection_canvas.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_shop.add_child(_collection_canvas)
	_collection_canvas.size = Vector2(1672,941)
	var wardrobe_art := TextureRect.new()
	wardrobe_art.texture = MENU_ART.texture("main_backdrop")
	wardrobe_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	wardrobe_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	wardrobe_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_collection_canvas.add_child(wardrobe_art)
	wardrobe_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	PETALS.attach(_collection_canvas)
	var body := VBoxContainer.new()
	body.name = "CollectionContent"
	_collection_canvas.add_child(body)
	body.position = Vector2(622,88)
	body.size = Vector2(964,770)
	body.add_theme_constant_override("separation",18)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation",20)
	body.add_child(top)
	_shop_title = _label("Wardrobe",42)
	MENU_ART.style_heading(_shop_title,_font)
	_shop_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_shop_title)
	_collection_back = _button("Back",_close_shop)
	_collection_back.custom_minimum_size = Vector2(196,64)
	top.add_child(_collection_back)
	var crest := MENU_ART.texture("pause_crest")
	if crest!=null:
		var ornament := TextureRect.new()
		ornament.texture = crest
		ornament.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ornament.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ornament.custom_minimum_size = Vector2(267,42)
		ornament.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		ornament.mouse_filter = Control.MOUSE_FILTER_IGNORE
		body.add_child(ornament)
	_collection_tabs = HBoxContainer.new()
	_collection_tabs.name = "CategoryFilters"
	_collection_tabs.add_theme_constant_override("separation",8)
	body.add_child(_collection_tabs)
	for spec in [["All","*"],["Dresses","dress"],["Hooks","hook"],["Spells","spell_glow"],["Accessories","accessories"]]:
		var filter_key: String = spec[1]
		var tab := _button(str(spec[0]),_select_collection_filter.bind(filter_key))
		tab.toggle_mode = true
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab.custom_minimum_size = Vector2(142,66)
		tab.add_theme_font_size_override("font_size",19 if filter_key=="accessories" else 23)
		_collection_tabs.add_child(tab)
		_filter_buttons[filter_key] = tab
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation",22)
	body.add_child(row)
	var scroll := ScrollContainer.new()
	scroll.name = "OwnedItems"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_child(scroll)
	_cards = VBoxContainer.new()
	_cards.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cards.add_theme_constant_override("separation",14)
	scroll.add_child(_cards)
	_preview_frame = PanelContainer.new()
	_preview_frame.custom_minimum_size.x = 244
	_preview_frame.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_preview_frame.add_theme_stylebox_override("panel",_collection_surface(Color("cba2ba"),0.54))
	row.add_child(_preview_frame)
	var preview_col := VBoxContainer.new()
	preview_col.add_theme_constant_override("separation",12)
	_preview_frame.add_child(preview_col)
	var preview_title := _label("Mirror",27)
	preview_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	preview_col.add_child(preview_title)
	_preview_icon = TextureRect.new()
	_preview_icon.custom_minimum_size = Vector2(208,235)
	_preview_icon.self_modulate.a = 0.0
	_preview_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_preview_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_preview_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview_col.add_child(_preview_icon)
	_mirror = preload("res://ui/wardrobe_mirror.gd").new()
	_preview_icon.add_child(_mirror)
	_mirror.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_preview = _label("",21)
	_preview.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	preview_col.add_child(_preview)
	_tint_picker = OptionButton.new()
	MENU_ART.style_dropdown(_tint_picker,_font)
	_tint_picker.add_theme_font_size_override("font_size",19)
	preview_col.add_child(_tint_picker)
	_tint_picker.item_selected.connect(func(index: int) -> void:
		if not _preview_entry.is_empty():
			_try_on(_preview_entry,index))
	_tint_picker.hide()
	var preview_note := _label("Try on before wearing.\nCosmetic changes only.",17)
	preview_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	preview_col.add_child(preview_note)
	var reset := _button("Reset preview",_reset_preview)
	reset.custom_minimum_size.y = 64
	reset.add_theme_font_size_override("font_size",19)
	preview_col.add_child(reset)
	var browse := _button("Browse looks",func() -> void:
		_browse_looks = not _browse_looks
		_reset_preview()
		_refresh_cards())
	preview_col.add_child(browse)
	var footer := HBoxContainer.new()
	body.add_child(footer)
	_status = _label("",20)
	_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(_status)
	_shop.resized.connect(_fit_collection)
	_fit_collection()
	_wardrobe_reference = REFERENCE.new()
	_shop.add_child(_wardrobe_reference)
	if _wardrobe_reference.configure("exact_wardrobe_live"):
		_carousel = CAROUSEL.new()
		_wardrobe_reference.add_child(_carousel)
		if not _carousel.configure(_wardrobe_reference,_cos,_close_shop,_open_collection.bind("*")):
			_wardrobe_reference.painted_button("Hook",Rect2(438,175,294,416),_open_collection.bind("hook"))
			_wardrobe_reference.painted_button("Spell",Rect2(735,223,214,320),_open_collection.bind("spell_glow"))
			for spec in [["Halo",Rect2(954,223,220,320),"headpiece"],["Wings",Rect2(1178,223,222,320),"wings"],["Trail",Rect2(1408,223,213,320),"trail"]]:
				_wardrobe_reference.painted_button(spec[0],spec[1],_open_collection.bind(spec[2]))
			_wardrobe_reference.painted_button("Previous collection",Rect2(378,357,65,90),_open_collection.bind("*"))
			_wardrobe_reference.painted_button("Next collection",Rect2(1620,352,48,100),_open_collection.bind("*"))
			_wardrobe_reference.painted_button("Back",Rect2(710,826,264,83),_close_shop)
			_wardrobe_reference.painted_button("Equipped hook",Rect2(1124,651,375,85),_open_collection.bind("hook"))
			_wardrobe_name = _wardrobe_reference.text_at(Rect2(510,620,300,42),"",29)
			_wardrobe_detail = _wardrobe_reference.text_at(Rect2(543,675,235,37),"",23)
			_wardrobe_state = _wardrobe_reference.text_at(Rect2(1170,667,275,45),"",28)
	_wardrobe_reference.hide()
	_shop.hide()

func _fit_collection() -> void:
	var extent := _shop.size
	var factor := minf(maxf(1.0,extent.x)/1672.0,maxf(1.0,extent.y)/941.0)
	_collection_canvas.scale = Vector2.ONE*factor
	_collection_canvas.position = (extent-Vector2(1672,941)*factor)*0.5

func _collection_surface(accent: Color,opacity: float = 0.60) -> StyleBoxFlat:
	var surface := MENU_ART.record_row(accent)
	surface.bg_color = Color("19141f",opacity)
	surface.set_corner_radius_all(13)
	surface.set_content_margin_all(15)
	return surface

func _matches_slot(slot: String) -> bool:
	return _wardrobe_filter in ["","*"] or slot==_wardrobe_filter or (_wardrobe_filter=="accessories" and slot in ["headpiece","companion","wings","trail"])

func _select_collection_filter(slot: String) -> void:
	if _store_mode:
		return
	_wardrobe_filter = slot
	_refresh_cards()

func _empty_collection_card() -> void:
	var empty := PanelContainer.new()
	empty.name = "EmptyCollection"
	empty.custom_minimum_size.y = 265
	empty.add_theme_stylebox_override("panel",_collection_surface(Color("bba0b5"),0.44))
	_cards.add_child(empty)
	var content := VBoxContainer.new()
	content.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_theme_constant_override("separation",14)
	empty.add_child(content)
	var rose := MENU_ART.texture("slider_rose")
	if rose!=null:
		var icon := TextureRect.new()
		icon.texture = rose
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.custom_minimum_size = Vector2(52,52)
		icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		content.add_child(icon)
	var title := _label("Your memories await" if _cos.owned.is_empty() else "No items in this category",29)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(title)
	var hint := _label("Solve puzzles to discover new looks.\nYour earned cosmetics will appear here." if _cos.owned.is_empty() else "Choose another category to view your collection.",21)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(hint)

var _store_mode := true
func _open_shop(store_mode: bool) -> void:
	_store_mode = store_mode
	_wardrobe_filter = ""
	_shop_title.text = "Shop" if store_mode else "Wardrobe"
	_refresh_cards()
	_shop.show()
	_wardrobe_reference.visible = not store_mode and _wardrobe_reference.available
	_collection_canvas.visible = not _wardrobe_reference.visible
	if _wardrobe_reference.visible:
		_sync_wardrobe_reference()
	_shop_tween = MENU_MOTION.reveal(_shop,_shop_tween,0.38,true)

func _open_collection(slot: String) -> void:
	_wardrobe_filter = slot
	_wardrobe_reference.hide()
	_collection_canvas.show()
	_refresh_cards()
	_shop_title.text = "Wardrobe collection"
	_shop_tween = MENU_MOTION.reveal(_shop,_shop_tween,0.38,true)

func _sync_wardrobe_reference() -> void:
	if not _wardrobe_reference.available:
		return
	if is_instance_valid(_carousel) and _carousel.available:
		_carousel.reset()
		return
	var index := int(_cos.equipped.get("hook",-1))
	if index>=0 and index<_cos.owned.size():
		var inst: Dictionary = _cos.owned[index]
		var entry: Dictionary = _cos.item(inst.id)
		_wardrobe_name.text = str(entry.get("name","Rose Hook"))
		_wardrobe_detail.text = str(_cos.TIER_NAMES[int(entry.get("tier",0))])
	else:
		_wardrobe_name.text = "Rose Hook"
		_wardrobe_detail.text = "Default"
	_wardrobe_state.text = "✓  Equipped"

func _close_shop() -> void:
	_browse_looks = false
	_reset_preview()
	if _wardrobe_filter!="" and not _store_mode and _wardrobe_reference.available:
		_wardrobe_filter = ""
		_sync_wardrobe_reference()
		_wardrobe_reference.show()
		_collection_canvas.hide()
		_shop_tween = MENU_MOTION.reveal(_shop,_shop_tween,0.38,true)
		return
	if _direct_entry:
		Controls.scene_to(_return_path)
		return
	if _shop_tween!=null and _shop_tween.is_valid():
		_shop_tween.kill()
	_shop.modulate.a = 1.0
	_shop.hide()
	_reset_preview()

func _reset_preview() -> void:
	_preview_id = ""
	_preview_entry.clear()
	_preview_look = _cos.equipped_look()
	_preview_color = _cos.dress_color()
	if is_instance_valid(_preview):
		_preview.text = "Current look"
		_preview_icon.texture = _idle_frames[0]
		_preview_icon.modulate = _preview_color
		_mirror.set_look(_preview_look)
		_tint_picker.hide()

func _fixed_owned(entry: Dictionary) -> bool:
	for inst: Dictionary in _cos.owned:
		if inst.id == entry.id and int(inst.tint) == 0 and int(inst.wear) == 0 and not bool(inst.shimmer):
			return true
	return false

func _try_on(entry: Dictionary, tint: int = 0) -> void:
	if not _cos.cosmetic_art_available(str(entry.id)):
		_preview.text = "Artwork not installed · "+str(entry.name)
		return
	tint = clampi(tint,0,entry.tints.size()-1)
	_preview_id = str(entry.id)
	_preview_entry = entry.duplicate(true)
	_preview_look[str(entry.slot)] = {"id":entry.id,"tint":tint}
	_preview_color = _cos.dress_color_for(_preview_look.get("dress",{}))
	_preview.text = "%s · %s\nPreview only" % [entry.name,entry.tints[tint][0]]
	_mirror.set_look(_preview_look)
	_tint_picker.clear()
	for choice: Array in entry.tints:
		_tint_picker.add_item(str(choice[0]))
	_tint_picker.select(tint)
	_tint_picker.show()

func _set_icon(icon: TextureRect, entry: Dictionary, tint: Color) -> void:
	var painted_icon: Texture2D = _cos.icon_texture(str(entry.id))
	if painted_icon!=null:
		icon.texture = painted_icon
		icon.modulate = Color.WHITE
		return
	if entry.id == _cos.SECRET_HOOK:
		icon.texture = _cos.secret_hook_texture()
		icon.modulate = Color.WHITE
		return
	var texture: Texture2D = _cos.look_texture(str(entry.id))
	if texture!=null:
		icon.texture = texture
		icon.modulate = Color.WHITE
	else:
		icon.texture = _idle_frames[0] if entry.slot == "dress" else null
		icon.modulate = tint

func _refresh_cards() -> void:
	_collection_tabs.visible = not _store_mode
	for key: String in _filter_buttons:
		(_filter_buttons[key] as Button).set_pressed_no_signal(key==("*" if _wardrobe_filter=="" else _wardrobe_filter))
	for child in _cards.get_children():
		_cards.remove_child(child)
		child.queue_free()
	if _store_mode:
		for entry: Dictionary in _store.products():
			_add_card(entry,-1)
		_status.text = "Fixed looks only. Billing unavailable · planned prices are not live offers."
		var restore := _button("Restore purchases (unavailable)",func() -> void: pass)
		restore.disabled = true
		_cards.add_child(restore)
	else:
		for i in _cos.owned.size():
			var entry: Dictionary = _cos.item(_cos.owned[i].id)
			if _matches_slot(str(entry.get("slot",""))):
				_add_card(entry,i)
		if _browse_looks:
			for entry: Dictionary in _cos.CATALOG:
				if not bool(entry.get("secret",false)) and _matches_slot(str(entry.slot)) and not _cos.has_seen(str(entry.id)):
					_add_card(entry,-2)
		if _cards.get_child_count()==0:
			_empty_collection_card()
		_status.text = ("All looks · Preview only for unowned items" if _browse_looks else "%d collected  ·  Thread: %d" % [_cos.owned.size(),_cos.thread])

func _add_card(entry: Dictionary, index: int) -> void:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel",_collection_surface(_cos.TIER_COLORS[int(entry.tier)]))
	_cards.add_child(card)
	var row := HBoxContainer.new()
	card.add_child(row)
	var icon := TextureRect.new()
	icon.custom_minimum_size = Vector2(96,96)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(icon)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(info)
	var tint := int(_cos.owned[index].tint) if index >= 0 else 0
	_set_icon(icon,entry,Color.WHITE.lerp(Color(str(entry.tints[tint][1])),0.55))
	info.add_child(_label(entry.name,25))
	info.add_child(_label("%s · %s · %s" % [_cos.TIER_NAMES[int(entry.tier)],entry.tints[tint][0],_cos.WEARS[int(_cos.owned[index].wear)] if index >= 0 else "Pristine"],16))
	var buttons := HBoxContainer.new()
	info.add_child(buttons)
	if not _cos.cosmetic_art_available(str(entry.id)):
		info.add_child(_label("Artwork not installed · ownership preserved",17))
		return
	buttons.add_child(_button("Try on",func() -> void: _try_on(entry,tint)))
	if index >= 0:
		var worn: bool = int(_cos.equipped.get(str(entry.slot),-1))==index
		var wear := _button("Equipped" if worn else "Wear",func() -> void: _cos.equip(index); _reset_preview())
		wear.disabled = worn
		buttons.add_child(wear)
	elif index==-2:
		info.add_child(_label("Not collected · Try on",17))
	elif _fixed_owned(entry):
		info.add_child(_label("OWNED",17))
	else:
		info.add_child(_label("Planned: %s" % PLANNED_PRICES[entry.sku] if PLANNED_PRICES.has(entry.sku) else "Price pending",16))
		var buy := _button("Unavailable",func() -> void: pass)
		buy.disabled = true
		buttons.add_child(buy)

func _gui_input(event: InputEvent) -> void:
	if _shop.visible:
		return
	var art_rect := _paint_rect()
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and event.position.y > art_rect.position.y + art_rect.size.y * 0.62 and event.position.y < art_rect.position.y + art_rect.size.y * 0.88:
		_target_x = clampf((event.position.x - art_rect.position.x) / maxf(art_rect.size.x, 1.0), 0.08, 0.91)
		accept_event()
	elif event is InputEventScreenTouch and event.pressed and event.position.y > art_rect.position.y + art_rect.size.y * 0.62 and event.position.y < art_rect.position.y + art_rect.size.y * 0.88:
		_target_x = clampf((event.position.x - art_rect.position.x) / maxf(art_rect.size.x, 1.0), 0.08, 0.91)
		accept_event()

func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and _shop.visible:
		_close_shop()
		var viewport := get_viewport()
		if is_instance_valid(viewport):
			viewport.set_input_as_handled()

# ---------------------------------------------------------------------------- personal trophy cabinet
func _build_display() -> void:
	_display_backing = NinePatchRect.new()
	_display_backing.texture = load("res://art/ui/panel.png") as Texture2D
	_display_backing.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in [SIDE_LEFT,SIDE_RIGHT,SIDE_TOP,SIDE_BOTTOM]:
		_display_backing.set_patch_margin(side,24)
	_display_backing.modulate = Color(0.82,0.74,0.89,0.88)
	add_child(_display_backing)
	for i in StopwatchRecords.DISPLAY_SLOTS:
		var piece := Sprite2D.new()
		add_child(piece)
		_display_pieces.append(piece)
	for i in 2:
		var piece := Sprite2D.new()
		add_child(piece)
		_decoration_pieces.append(piece)

func _layout_display(rect: Rect2) -> void:
	if not is_instance_valid(_display_backing):
		return
	var k := maxf(0.25,rect.size.y/720.0)
	var center := rect.position+rect.size*Vector2(0.70,0.40)
	_display_backing.position = center-Vector2(112,86)*k
	_display_backing.size = Vector2(224,172)*k
	for i in _display_pieces.size():
		var piece := _display_pieces[i]
		piece.position = center+Vector2(float(i%3-1)*65.0, -40.0 if i<3 else 37.0)*k
		piece.scale = Vector2.ONE*0.43*k
	for i in _decoration_pieces.size():
		var piece := _decoration_pieces[i]
		piece.position = rect.position+rect.size*Vector2(0.58+0.25*float(i),0.66)
		if piece.texture!=null:
			piece.scale = Vector2.ONE*(65.0*k/maxf(1.0,maxf(piece.texture.get_width(),piece.texture.get_height())))

func _refresh_display() -> void:
	var rooms := _records.displayed_rooms()
	var any := false
	for i in _display_pieces.size():
		var piece := _display_pieces[i]
		piece.texture = StopwatchRecords.texture_for(int(_records.entry(rooms[i]).tier))
		piece.visible = piece.texture!=null
		any = any or piece.visible
	_display_backing.visible = any
	for i in _decoration_pieces.size():
		var id := _records.decoration(i)
		var piece := _decoration_pieces[i]
		piece.texture = null if id==0 else load(StopwatchRecords.DECOR_PATHS[id]) as Texture2D
		piece.visible = piece.texture!=null
	_layout_display(_paint_rect())

func _build_records_panel() -> void:
	_record_panel = ColorRect.new()
	_record_panel.color = Color("100d17",0.9)
	_record_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_record_panel)
	PETALS.attach(_record_panel)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for edge in ["left","right","top","bottom"]:
		margin.add_theme_constant_override("margin_"+edge,18)
	_record_panel.add_child(margin)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel",_style())
	margin.add_child(panel)
	var col := VBoxContainer.new()
	panel.add_child(col)
	var title_row := HBoxContainer.new()
	col.add_child(title_row)
	var title := _label("The Cabinet of Time",26)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_row.add_child(title)
	title_row.add_child(_button("Close",func() -> void: _record_panel.hide()))
	col.add_child(_label("Personal bests · optional route stopwatches · decorate your parlour",16))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(scroll)
	_record_rows = VBoxContainer.new()
	_record_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_record_rows.add_theme_constant_override("separation",8)
	scroll.add_child(_record_rows)
	_record_panel.hide()

func _open_records() -> void:
	_records = StopwatchRecords.new()
	_refresh_record_rows()
	_record_panel.show()
	_records_tween = MENU_MOTION.reveal(_record_panel,_records_tween,0.38,true)

func _refresh_record_rows() -> void:
	for child in _record_rows.get_children():
		_record_rows.remove_child(child)
		child.queue_free()
	for i in 2:
		var row := HBoxContainer.new()
		_record_rows.add_child(row)
		row.add_child(_label("Decoration %d" % (i+1),18))
		var choice := OptionButton.new()
		choice.custom_minimum_size = Vector2(200,44)
		for name_of_decoration in StopwatchRecords.DECORATIONS:
			choice.add_item(name_of_decoration)
		choice.select(_records.decoration(i))
		choice.item_selected.connect(func(value: int) -> void: _records.set_decoration(i,value); _refresh_display())
		MENU_ART.style_dropdown(choice,_font)
		row.add_child(choice)
	for i in StopwatchRecords.ROOMS.size():
		var room: String = StopwatchRecords.ROOMS[i]
		var data := _records.entry(room)
		var tier: int = data.tier
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel",MENU_ART.record_row(StopwatchRecords.COLORS[tier] if tier>=0 else Color("8d829d")))
		_record_rows.add_child(card)
		var row := HBoxContainer.new()
		card.add_child(row)
		var icon := TextureRect.new()
		icon.custom_minimum_size = Vector2(58,64)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture = StopwatchRecords.texture_for(tier)
		row.add_child(icon)
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info)
		info.add_child(_label(StopwatchRecords.NAMES[i],20))
		var description := "Best  %s  ·  Route  %s" % [StopwatchRecords.format_time(int(data.best)),StopwatchRecords.format_time(int(data.route_best))]
		info.add_child(_label(description,16))
		var trophy := _label(StopwatchRecords.TIERS[tier]+" Stopwatch" if tier>=0 else "—",16)
		if tier>=0:
			trophy.add_theme_color_override("font_color",StopwatchRecords.COLORS[tier])
		info.add_child(trophy)
		var display := OptionButton.new()
		display.custom_minimum_size = Vector2(124,48)
		display.add_item("Not displayed")
		for slot in StopwatchRecords.DISPLAY_SLOTS:
			display.add_item("Display %d" % (slot+1))
		display.disabled = tier<0
		display.select(_records.displayed_rooms().find(room)+1)
		display.item_selected.connect(func(slot: int) -> void: _place_trophy(room,slot))
		MENU_ART.style_dropdown(display,_font)
		row.add_child(display)
		row.add_child(_button("Replay",func() -> void: Controls.scene_to("res://rooms/"+room+".tscn")))

func _place_trophy(room: String,choice: int) -> void:
	if choice==0:
		var old := _records.displayed_rooms().find(room)
		if old>=0:
			_records.place("",old)
	else:
		_records.place(room,choice-1)
	_refresh_display()
	_refresh_record_rows.call_deferred()
