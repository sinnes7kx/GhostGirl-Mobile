extends Control
## Quiet inter-wing hub. Preview is local; it never grants ownership or mutates gameplay.
## Memory Chests she has earned and not opened yet wait here, and only those: none are sold.
const ROOM_ART := "res://art/parlour/attic.jpg"
const BACKDROP_FIT := preload("res://effects/backdrop_fit.gd")
const ATLASES := preload("res://player/animation_atlases.gd")
const GIRL_FRAMES := preload("res://player/ghost_girl_frames.tres")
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
var _cards: GridContainer
var _status: Label
var _preview: Label
var _font := SystemFont.new()
var _preview_id := ""
var _preview_color := Color.WHITE
var _preview_icon: TextureRect
var _mirror: Control
var _preview_look: Dictionary = {}
var _preview_skin: Dictionary = {} ## the entry of Cosmetics.SKINS being looked at, if any
var _preview_entry: Dictionary = {}
var _tint_picker: OptionButton
var _craft_button: Button
var _browse_looks := false
var _browse_button: Button
var _stage: Control
var _view_button: Button
var _wear_button: Button
var _details: Label
var _notice: Label
var _selected := -1               ## index in `owned` of the look being tried on, -1 for none
var _time := 0.0
var _x := 0.44
var _target_x := 0.44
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
	_ghost = Sprite2D.new()
	_ghost.flip_h = true
	add_child(_ghost)
	_reflection = Sprite2D.new()
	_reflection.modulate = Color(0.8, 0.84, 1.0, 0.28)
	add_child(_reflection)
	_records = StopwatchRecords.new()
	_build_display()
	_build_ui()
	_build_records_panel()
	_refresh_display()
	_cos.check_chest_rewards()
	_cos.collection_changed.connect(_refresh_cards)
	_cos.collection_changed.connect(_refresh_chests)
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

func _paint_rect() -> Rect2:
	return BACKDROP_FIT.contained_rect(size,Vector2(_art.get_size()) if _art!=null else Vector2(1280,720))

func _layout_world() -> void:
	var art_rect := _paint_rect()
	var k := maxf(0.25, art_rect.size.y / 720.0)
	_ghost.scale = Vector2.ONE * k * 1.15 * ATLASES.ART_SCALE
	_reflection.scale = Vector2.ONE * k * 0.9 * ATLASES.ART_SCALE
	_ghost.position = art_rect.position + Vector2(art_rect.size.x * _x, art_rect.size.y * 0.775)
	_reflection.position = art_rect.position + Vector2(art_rect.size.x * 0.087, art_rect.size.y * 0.678)
	_layout_display(art_rect)

func _process(delta: float) -> void:
	_time += delta
	# The optional clockwork ornament moves like the nave's background cogs.
	for i in _decoration_pieces.size():
		var piece := _decoration_pieces[i]
		piece.rotation = _time*0.19*(1.0 if i==0 else -1.0) if _records.decoration(i)==2 else 0.0
	if not _shop.visible and not _record_panel.visible and not is_instance_valid(_chest_offer) and InputMap.has_action("move_left") and InputMap.has_action("move_right"):
		var axis := Input.get_axis("move_left", "move_right")
		if absf(axis) > 0.1:
			_target_x = clampf(_x + axis * 0.35 * delta, 0.08, 0.91)
	var moving := absf(_target_x - _x) > 0.001
	if moving:
		_ghost.flip_h = _target_x < _x
		_x = move_toward(_x, _target_x, delta * 0.20)
	else:
		_ghost.flip_h = _x > 0.15
	var clip := "stroll" if moving else "hook_idle"
	_reflection.flip_h = not _ghost.flip_h
	for sprite: Sprite2D in [_ghost, _reflection]:
		ATLASES.show_cell(sprite, GIRL_FRAMES, clip + "_right", ATLASES.frame_at(clip, _time, ATLASES.figure(_cos.clothes_for(_preview_look))))
		sprite.offset = ATLASES.offset(-1 if sprite.flip_h else 1, _cos.clothes_for(_preview_look).shoes)
		ATLASES.wear(sprite, _cos.clothes_for(_preview_look))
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
const RARITY := preload("res://effects/rarity.gd")
const CHEST_OFFER := preload("res://ui/chest_offer.gd")
var _chest_offer: Control
var _chest_nav: Button
var _chest_shortcut: Button       ## the same, from inside the wardrobe
var _chest_note: PanelContainer

func _style(tint: Color = GOLD) -> StyleBoxTexture:
	var s := GOTHIC.style(GOTHIC.PANEL, 22.0, 22.0, Color.WHITE.lerp(tint, 0.25))
	s.set_content_margin_all(15)
	return s

func _button(value: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = value
	# The engraved frame needs ~152px of nine-patch margins; narrower buttons
	# collapse the frame into an oval that overlaps the label.
	b.custom_minimum_size = Vector2(186,58)
	b.add_theme_font_override("font",_font)
	b.add_theme_font_size_override("font_size",19)
	MENU_ART.style_button(b,_font)
	b.add_theme_font_size_override("font_size",22)
	_bleed_frame(b)
	b.pressed.connect(action)
	return b

## The painted frame carries ~41px of transparent padding per side; let it
## bleed past the hitbox so the visible frame wraps the whole label.
func _bleed_frame(b: Button) -> void:
	for state in ["normal","hover","pressed","hover_pressed","disabled"]:
		var box := b.get_theme_stylebox(state) as StyleBoxTexture
		if box!=null:
			box.expand_margin_left = 34.0
			box.expand_margin_right = 34.0
			box.expand_margin_top = 6.0
			box.expand_margin_bottom = 6.0

func _style_authored_button(button: Button, action: Callable) -> void:
	var font_size := button.get_theme_font_size("font_size")
	MENU_ART.style_button(button,_font)
	button.add_theme_font_size_override("font_size",font_size)
	_bleed_frame(button)
	button.pressed.connect(action)

## A button whose frame is part of the painting (no art), or one big piece of it that is never cut in nine.
func _style_painted_button(button: Button, art: Texture2D, action: Callable) -> void:
	var font_size := button.get_theme_font_size("font_size")
	MENU_ART.style_button(button,_font)
	button.add_theme_font_size_override("font_size",font_size)
	for state in ["normal","hover","pressed","hover_pressed","disabled"]:
		if art==null:
			button.add_theme_stylebox_override(state,StyleBoxEmpty.new())
			continue
		var box := StyleBoxTexture.new()
		box.texture = art
		box.modulate_color = {"hover":Color(1.18,1.10,1.16),"pressed":Color(0.86,0.78,0.92),"disabled":Color(0.70,0.66,0.76,0.75)}.get(state,Color.WHITE)
		button.add_theme_stylebox_override(state,box)
	button.pressed.connect(action)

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
	_chest_nav = _button("Memory Chest",_open_chests)
	nav.add_child(_chest_nav)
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
	_collection_canvas = preload("res://ui/wardrobe_collection.tscn").instantiate()
	_shop.add_child(_collection_canvas)
	PETALS.attach(_collection_canvas)
	_shop_title = _collection_canvas.get_node("Title")
	MENU_ART.style_heading(_shop_title,_font)
	_shop_title.add_theme_color_override("font_color",Color("edbdc0"))
	_collection_back = _collection_canvas.get_node("Back")
	_style_painted_button(_collection_back,null,_close_shop)
	_collection_tabs = _collection_canvas.get_node("CategoryFilters")
	for spec in [["All","*"],["Skins","skin"],["Dresses","dress"],["Hair","hairstyle"],["Shoes","shoes"],["Hooks","hook"],["Spells","spell_glow"],["Accessories","accessories"]]:
		var filter_key: String = spec[1]
		var tab := _collection_tabs.get_node(spec[0]) as Button
		_style_authored_button(tab,_select_collection_filter.bind(filter_key))
		_filter_buttons[filter_key] = tab
	_cards = _collection_canvas.get_node("Items/Cards")
	_preview_icon = _collection_canvas.get_node("PreviewIcon")
	_mirror = _preview_icon.get_node("Mirror")
	_stage = _collection_canvas.get_node("Stage3D")
	_view_button = _collection_canvas.get_node("ViewToggle")
	_style_authored_button(_view_button,func() -> void: _set_view_3d(not _stage.visible))
	_preview = _collection_canvas.get_node("SelectedLook")
	_details = _collection_canvas.get_node("Details")
	_notice = _collection_canvas.get_node("Notice")
	_tint_picker = _collection_canvas.get_node("TintPicker")
	MENU_ART.style_dropdown(_tint_picker,_font)
	_tint_picker.add_theme_font_size_override("font_size",19)
	_bleed_frame(_tint_picker)
	for state in ["normal","hover","pressed","hover_pressed"]:
		_tint_picker.get_theme_stylebox(state).content_margin_left = 44.0
	_tint_picker.item_selected.connect(func(index: int) -> void:
		if not _preview_entry.is_empty():
			_try_on(_preview_entry,index))
	_tint_picker.hide()
	var action_art := load("res://art/menu/wardrobe_action.webp") as Texture2D
	_wear_button = _collection_canvas.get_node("Wear")
	_style_painted_button(_wear_button,action_art,_wear_selected)
	_craft_button = _collection_canvas.get_node("Craft")
	_style_painted_button(_craft_button,action_art,_craft_selected)
	_style_authored_button(_collection_canvas.get_node("Reset"),_reset_preview)
	_browse_button = _collection_canvas.get_node("Browse")
	_style_authored_button(_browse_button,func() -> void:
		_browse_looks = not _browse_looks
		_reset_preview()
		_refresh_cards())
	_status = _collection_canvas.get_node("Status")
	_set_view_3d(true)
	_shop.resized.connect(_fit_collection)
	_fit_collection()
	_wardrobe_reference = preload("res://ui/wardrobe_menu.tscn").instantiate()
	_shop.add_child(_wardrobe_reference)
	if _wardrobe_reference.configure("exact_wardrobe_live"):
		_carousel = _wardrobe_reference.get_node("Carousel")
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
	_chest_shortcut = _button("Memory Chest",_open_chests)
	_chest_shortcut.name = "MemoryChestShortcut"
	_shop.add_child(_chest_shortcut)
	_chest_shortcut.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_chest_shortcut.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_chest_shortcut.offset_right = -52.0
	_chest_shortcut.offset_top = 14.0
	_refresh_chests()
	_shop.hide()

func _fit_collection() -> void:
	var extent := _shop.size
	var factor := minf(maxf(1.0,extent.x)/1672.0,maxf(1.0,extent.y)/941.0)
	_collection_canvas.scale = Vector2.ONE*factor
	_collection_canvas.position = (extent-Vector2(1672,941)*factor)*0.5

func _matches_slot(slot: String) -> bool:
	return _wardrobe_filter in ["","*"] or slot==_wardrobe_filter or (_wardrobe_filter=="accessories" and slot in ["headpiece","companion","wings","trail"])

func _select_collection_filter(slot: String) -> void:
	if _store_mode:
		return
	_wardrobe_filter = slot
	_refresh_cards()

func _empty_collection_card() -> void:
	var none: bool = _cos.owned.is_empty()
	var hint := _label("Your memories await.\nSolve puzzles to discover new looks." if none else "Nothing here yet.\nChoose another category.",25)
	hint.name = "EmptyCollection"
	hint.custom_minimum_size = Vector2(1020,300)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_cards.add_child(hint)

## Her chests, one after another, on the attic floor; with none waiting, how to earn the next.
func _open_chests() -> void:
	if is_instance_valid(_chest_offer) or is_instance_valid(_chest_note):
		return
	var from_wardrobe := _shop.visible
	if _cos.chests.is_empty():
		_show_chest_note()
		return
	_shop.hide()
	var art_rect := _paint_rect()
	var spot := art_rect.position + art_rect.size * Vector2(0.53,0.775)
	_chest_offer = CHEST_OFFER.new(_cos.chests,self,spot,maxf(0.25,art_rect.size.y/720.0)*1.45)
	add_child(_chest_offer)
	_chest_offer.finished.connect(func() -> void:
		_reset_preview()
		_refresh_chests()
		if from_wardrobe:
			_open_shop(false))

func _refresh_chests() -> void:
	var waiting: int = _cos.chests.size()
	for button: Button in [_chest_nav,_chest_shortcut]:
		button.text = "Memory Chest" if waiting==0 else "Memory Chest · %d" % waiting

func _show_chest_note() -> void:
	_chest_note = PanelContainer.new()
	_chest_note.name = "ChestNote"
	_chest_note.add_theme_stylebox_override("panel",_style())
	var col := VBoxContainer.new()
	col.custom_minimum_size.x = 520.0
	col.add_theme_constant_override("separation",10)
	_chest_note.add_child(col)
	var found: int = _cos.watch_total() % _cos.WATCHES_PER_CHEST
	for line: Array in [["No chest is waiting",28],["Every third pocket watch brings one: you have %d of %d. The Daily Moon Circuit gives a watch each day." % [found,_cos.WATCHES_PER_CHEST],19],["So does finishing a whole wing, and so does leaving some rooms your own way.",19],["Chests are only ever earned. They are never sold.",17]]:
		var label := _label(line[0],line[1])
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.custom_minimum_size.x = 520.0
		col.add_child(label)
	var close := _button("Close",_chest_note.queue_free)
	close.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(close)
	add_child(_chest_note)
	_chest_note.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_chest_note.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_chest_note.grow_vertical = Control.GROW_DIRECTION_BOTH
	_chest_note.reset_size()
	_chest_note.set_anchors_and_offsets_preset(Control.PRESET_CENTER,Control.PRESET_MODE_KEEP_SIZE)
	close.grab_focus()

var _store_mode := true
func _open_shop(store_mode: bool) -> void:
	_store_mode = store_mode
	_browse_looks = not store_mode # the Wardrobe always opens on every cosmetic there is
	_wardrobe_filter = ""
	_shop_title.text = "Shop" if store_mode else "Wardrobe"
	_refresh_cards()
	_shop.show()
	_chest_shortcut.visible = not store_mode
	_wardrobe_reference.visible = not store_mode and _wardrobe_reference.available
	_collection_canvas.visible = not _wardrobe_reference.visible
	if _wardrobe_reference.visible:
		_sync_wardrobe_reference()
	_shop_tween = MENU_MOTION.reveal(_shop,_shop_tween,0.38,true)

func _open_collection(slot: String) -> void:
	_browse_looks = true
	_wardrobe_filter = slot
	_wardrobe_reference.hide()
	_collection_canvas.show()
	_refresh_cards()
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
	_preview_skin = {}
	_preview_look = _cos.equipped_look()
	_preview_color = _cos.dress_color()
	if is_instance_valid(_preview):
		_selected = -1
		_preview.text = "Current look"
		_details.text = "As she is dressed now"
		_notice.text = ""
		_mark_card("")
		_show_dress(_preview_icon,_cos.clothes_for(_preview_look))
		_show_look()
		_tint_picker.hide()
		_sync_crafting()
		if _cos.FITTED_SLOTS.any(func(slot: String) -> bool: return not _cos.worn_instance(slot).is_empty() and not _cos.fits(str(_cos.worn_instance(slot).id),_preview_look)):
			_notice.text = WAITING

## Both views always wear the same look, so switching never changes what is being tried on.
func _show_look() -> void:
	_mirror.set_look(_preview_look)
	_stage.set_look(_preview_look)

func _set_view_3d(on: bool) -> void:
	_stage.visible = on
	_preview_icon.visible = not on
	_view_button.text = "Flat mirror" if on else "3D view"

func _fixed_owned(entry: Dictionary) -> bool:
	for inst: Dictionary in _cos.owned:
		if inst.id == entry.id and int(inst.tint) == 0 and int(inst.wear) == 0 and not bool(inst.shimmer):
			return true
	return false

const WAITING := "What does not fit her waits for the other skin."
const UNFIT := "Does not fit this skin yet."

## The whole of her changes, so what she wears is kept and only what fits is shown.
func _try_skin(entry: Dictionary) -> void:
	_reset_preview()
	_preview_skin = entry
	_preview_id = "skin:"+str(entry.id)
	_preview_look["skin"] = entry.id
	_preview.text = entry.name
	_details.text = "Skin"
	_mark_card(_preview_id)
	_show_look()
	_sync_crafting()

func _try_on(entry: Dictionary, tint: int = 0, owned_index: int = -1) -> void:
	_preview_skin = {}
	if not _cos.cosmetic_art_available(str(entry.id)):
		# Nothing to try on, so she keeps what she has on.
		_preview_id = str(entry.id)
		_preview_entry.clear()
		_selected = -1
		_tint_picker.hide()
		_sync_crafting()
		_preview.text = "Artwork not installed · "+str(entry.name)
		_mark_card(str(entry.id))
		_details.text = _cos.TIER_NAMES[int(entry.tier)]
		_notice.text = "Artwork not installed. You still own it." if _cos.has_seen(str(entry.id)) else "A painting for now, not wearable yet."
		return
	tint = clampi(tint,0,entry.tints.size()-1)
	_preview_id = str(entry.id)
	_preview_entry = entry.duplicate(true)
	_preview_look["skin"] = _cos.skin
	_preview_look[str(entry.slot)] = {"id":entry.id,"tint":tint}
	_preview_color = _cos.dress_color_for(_preview_look.get("dress",{}))
	_selected = _owned_index(str(entry.id),tint) if owned_index<0 else owned_index
	_preview.text = entry.name
	_details.text = "%s · %s" % [_cos.TIER_NAMES[int(entry.tier)],entry.tints[tint][0]]
	if _selected>=0 and int(_cos.owned[_selected].wear)>0:
		_details.text += " · "+_cos.WEARS[int(_cos.owned[_selected].wear)]
	_mark_card(str(entry.id))
	_show_look()
	_tint_picker.clear()
	for choice: Array in entry.tints:
		_tint_picker.add_item(str(choice[0]))
	_tint_picker.select(tint)
	_tint_picker.visible = entry.tints.size()>1
	_sync_crafting()

const DRIFTING := preload("res://effects/drifting_piece.gd")

func _set_icon(icon: TextureRect, entry: Dictionary, tint: Color) -> void:
	var painted_icon: Texture2D = _cos.wardrobe_icon(str(entry.id))
	if painted_icon!=null:
		icon.texture = painted_icon
		icon.modulate = tint
		if icon.has_meta("girl_layers"):
			icon.remove_meta("girl_layers")
		icon.material = DRIFTING.lit(_cos.shine(str(entry.id)))
		return
	if icon.has_meta("girl_layers"):
		icon.material = null
		icon.remove_meta("girl_layers")
	if entry.id == _cos.SECRET_HOOK:
		icon.texture = _cos.secret_hook_texture()
		icon.modulate = Color.WHITE
		return
	var texture: Texture2D = _cos.look_texture(str(entry.id))
	if texture!=null:
		if _cos.cells(str(entry.id))!=Vector2i.ONE or texture.get_width()>texture.get_height()*3:
			texture = _cos.wardrobe_icon(str(entry.id))
		icon.texture = texture
		icon.modulate = Color.WHITE
	elif entry.slot in ["dress","hairstyle","shoes"]:
		var clothes: Dictionary = _cos.clothes_for({str(entry.slot): {"id":entry.id}})
		clothes.color = tint if entry.slot=="dress" else Color.WHITE
		_show_dress(icon,clothes)
	else:
		icon.texture = null
		icon.modulate = tint

## Dresses without their own painting are shown on her, in their colour.
func _show_dress(icon: TextureRect, clothes: Dictionary) -> void:
	icon.texture = GIRL_FRAMES.get_frame_texture("hook_idle_right",0)
	icon.modulate = Color.WHITE
	ATLASES.dress(icon,"hook_idle")
	ATLASES.wear(icon,clothes)

func _refresh_cards() -> void:
	_sync_crafting()
	_collection_tabs.visible = not _store_mode
	for key: String in _filter_buttons:
		(_filter_buttons[key] as Button).set_pressed_no_signal(key==("*" if _wardrobe_filter=="" else _wardrobe_filter))
	for child in _cards.get_children():
		_cards.remove_child(child)
		child.queue_free()
	if _store_mode:
		for entry: Dictionary in _store.products():
			_add_card(entry,-1)
		_status.text = "Billing unavailable. No live offers."
		var restore := _button("Restore",func() -> void: pass)
		restore.tooltip_text = "Restore purchases (unavailable)"
		restore.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		restore.disabled = true
		_cards.add_child(restore)
	else:
		if _matches_slot("skin"):
			for entry: Dictionary in _cos.SKINS:
				if _cos.skin_available(str(entry.id)):
					_add_skin_card(entry)
		for i in _cos.owned.size():
			var entry: Dictionary = _cos.item(_cos.owned[i].id)
			if _matches_slot(str(entry.get("slot",""))):
				_add_card(entry,i)
		if _browse_looks:
			for entry: Dictionary in _cos.CATALOG:
				if _matches_slot(str(entry.slot)) and not _cos.has_seen(str(entry.id)):
					_add_card(entry,-2)
		if _cards.get_child_count()==0:
			_empty_collection_card()
		_status.text = "%d of %d looks  ·  %d Thread" % [_seen_count(),_cos.CATALOG.size(),_cos.thread]
	_browse_button.visible = not _store_mode
	_browse_button.text = "Owned only" if _browse_looks else "All looks"

func _seen_count() -> int:
	return _cos.CATALOG.filter(func(entry: Dictionary) -> bool: return _cos.has_seen(str(entry.id))).size()

func _add_skin_card(entry: Dictionary) -> void:
	var card := preload("res://ui/cosmetic_card.tscn").instantiate() as Button
	_cards.add_child(card)
	MENU_ART.FEEDBACK.attach(card)
	card.add_theme_stylebox_override("focus",StyleBoxEmpty.new())
	var id := "skin:"+str(entry.id)
	card.set_meta("cosmetic",id)
	card.set_meta("owned_index",-1)
	card.tooltip_text = "%s · Skin" % entry.name
	(card.get_node("Rarity") as Label).hide()
	_show_dress(card.get_node("Icon"),_cos.clothes_for({"skin":entry.id}))
	(card.get_node("Mark") as Label).visible = _cos.skin==entry.id
	card.pressed.connect(_try_skin.bind(entry))
	_glow(card,id==_preview_id)

func _add_card(entry: Dictionary, index: int) -> void:
	var card := preload("res://ui/cosmetic_card.tscn").instantiate() as Button
	_cards.add_child(card)
	MENU_ART.FEEDBACK.attach(card)
	card.add_theme_stylebox_override("focus",StyleBoxEmpty.new())
	card.set_meta("cosmetic",str(entry.id))
	card.set_meta("owned_index",index)
	var tint := int(_cos.owned[index].tint) if index >= 0 else 0
	var icon := card.get_node("Icon") as TextureRect
	_edge(card,_cos.TIER_COLORS[int(entry.tier)])
	# The two secret hooks keep their surprise; every other look can be seen and tried on before it is earned.
	if index == -2 and entry.get("secret",false):
		icon.hide()
		(card.get_node("UnknownIcon") as Label).show()
		card.tooltip_text = "A secret"
		card.pressed.connect(func() -> void:
			_reset_preview()
			_preview.text = "?"
			_details.text = _cos.TIER_NAMES[int(entry.tier)]+" · A secret"
			_notice.text = _cos.unlock_requirement(entry)
			_mark_card(str(entry.id)))
		return
	_set_icon(icon,entry,Color.WHITE.lerp(Color(str(entry.tints[tint][1])),0.55))
	card.tooltip_text = "%s · %s" % [entry.name,entry.tints[tint][0]]
	# Copies of one look differ by their tint alone, so each says which one it is.
	if index >= 0:
		var named := card.get_node("Tint") as Label
		named.text = str(entry.tints[tint][0])
		named.add_theme_color_override("font_color",Color.WHITE.lerp(Color(str(entry.tints[tint][1])),0.7))
		named.show()
	# Her own rare pieces shine; the ones still to be found wait quietly.
	if index>=0 and int(entry.tier)>=RARITY.SHINE_FROM and not icon.has_meta("girl_layers"):
		icon.material = RARITY.shine(int(entry.tier),_cos.TIER_COLORS[int(entry.tier)],_cos.shine(str(entry.id)))
	if index == -2:
		icon.modulate = Color(0.74,0.71,0.82,0.85)
	if not _store_mode and not _cos.fits(str(entry.id),_cos.equipped_look()):
		icon.modulate = Color(0.6,0.57,0.7,0.4)
		card.tooltip_text += " · "+UNFIT
	(card.get_node("Mark") as Label).visible = index>=0 and int(_cos.equipped.get(str(entry.slot),-1))==index
	card.pressed.connect(func() -> void: _try_on(entry,tint,index))
	_glow(card,str(entry.id)==_preview_id and (index<0 or index==_selected))

## The border of a card in the colour of its rarity, with a breath of it inside.
func _edge(card: Control, color: Color) -> void:
	(card.get_node("Rarity") as Label).add_theme_color_override("font_color",color)
	(card.get_node("Frame") as Control).self_modulate = color.lightened(0.12)
	var border := StyleBoxFlat.new()
	border.bg_color = Color(color,0.05)
	border.border_color = Color(color,0.85)
	border.set_border_width_all(2)
	border.set_corner_radius_all(13)
	border.shadow_color = Color(color,0.09)
	border.shadow_size = 5
	var edge := card.get_node("Edge") as Panel
	edge.add_theme_stylebox_override("panel",border)
	edge.show()

func _glow(card: Control, on: bool) -> void:
	(card.get_node("Glow") as Control).visible = on
	(card.get_node("Frame") as Control).visible = not on

## Light up the card of what is being looked at: the very one that is owned, or the only one there is.
func _mark_card(id: String) -> void:
	for card in _cards.get_children():
		if card.has_meta("cosmetic"):
			var index := int(card.get_meta("owned_index"))
			_glow(card,card.get_meta("cosmetic")==id and (index<0 or _selected<0 or index==_selected))

## Which owned piece has this colour, the worn one first.
func _owned_index(id: String, tint: int) -> int:
	var found := -1
	for i in _cos.owned.size():
		if _cos.owned[i].id==id and int(_cos.owned[i].tint)==tint:
			if int(_cos.equipped.get(str(_cos.item(id).slot),-1))==i:
				return i
			if found<0:
				found = i
	return found

func _wear_selected() -> void:
	if not _preview_skin.is_empty():
		var skin := _preview_skin
		_cos.choose_skin(str(skin.id))
		_try_skin(skin)
		return
	if _store_mode or _selected<0:
		return
	var entry := _preview_entry.duplicate(true)
	var index := _selected
	var slot := str(entry.slot)
	if int(_cos.equipped.get(slot,-1))==index:
		_cos.unequip(slot)
	else:
		_cos.equip(index)
		_try_on(entry,int(_cos.owned[index].tint),index)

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
const TROPHY_TALL := 46.0          ## a stopwatch in the cabinet, whatever the size of its painting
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
		piece.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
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
		if piece.texture!=null:
			piece.scale = Vector2.ONE*(TROPHY_TALL*k/maxf(1.0,piece.texture.get_height()))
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
		row.add_child(_button("Replay",func() -> void: Controls.scene_to(StopwatchRecords.scene_path(room))))

func _place_trophy(room: String,choice: int) -> void:
	if choice==0:
		var old := _records.displayed_rooms().find(room)
		if old>=0:
			_records.place("",old)
	else:
		_records.place(room,choice-1)
	_refresh_display()
	_refresh_record_rows.call_deferred()


## The one big button: wear what is owned, craft a colour that is not, or say why neither is possible.
func _sync_crafting() -> void:
	if not is_instance_valid(_craft_button):
		return
	var chosen := not _preview_entry.is_empty()
	var id := str(_preview_entry.get("id",""))
	var seen: bool = chosen and _cos.has_seen(id)
	var reason: String = _cos.craft_status(id,_tint_picker.selected) if chosen else ""
	_craft_button.visible = seen and not _store_mode and _selected<0
	_craft_button.disabled = not chosen or not reason.is_empty()
	_wear_button.visible = (chosen or not _preview_skin.is_empty()) and not _craft_button.visible
	if not _preview_skin.is_empty():
		_wear_button.disabled = _cos.skin==_preview_skin.id
		_wear_button.text = "Chosen" if _wear_button.disabled else "Choose"
		_notice.text = str(_preview_skin.note)
	if not chosen:
		return
	_notice.text = ""
	if _store_mode:
		_wear_button.disabled = true
		_wear_button.text = "Owned" if _fixed_owned(_preview_entry) else "Unavailable"
		_notice.text = "Planned: %s" % PLANNED_PRICES[_preview_entry.sku] if PLANNED_PRICES.has(_preview_entry.sku) else "Price pending"
	elif _craft_button.visible:
		_craft_button.text = "Craft · %d Thread" % _cos.THREAD_COST[int(_preview_entry.tier)]
		_notice.text = "%d Thread available" % _cos.thread + ("" if reason.is_empty() else " · "+reason)
	elif _selected>=0:
		_wear_button.disabled = false
		_wear_button.text = "Take off" if int(_cos.equipped.get(str(_preview_entry.slot),-1))==_selected else "Wear"
	else:
		_wear_button.disabled = true
		_wear_button.text = "Not earned yet" if not _preview_entry.get("preview_only",false) else "Coming later"
		_notice.text = _cos.unlock_requirement(_preview_entry)
	if not _store_mode and not _cos.fits(str(_preview_entry.id),_preview_look):
		if _wear_button.visible:
			_wear_button.disabled = true
			_wear_button.text = "Other skin only"
		_notice.text = UNFIT+(" It is kept for the other." if seen else "")

func _craft_selected() -> void:
	if _store_mode or _preview_entry.is_empty():
		return
	var tint := _tint_picker.selected
	if _cos.craft(str(_preview_entry.id),tint):
		_try_on(_preview_entry,tint)
	_sync_crafting()
