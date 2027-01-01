extends Node
## Headgear that goes round her head, the wings and the Rose Scythe, and cards that show their rarity and their tint.
const HeadWrap := preload("res://effects/head_wrap.gd")
const Stage := preload("res://ui/wardrobe_stage_3d.gd")
const WINGS := ["wings_black_lace","wings_rose_petal","wings_frost","wings_clockwork","wings_stained_glass"]
var failures := 0

func _ready() -> void:
	_run.call_deferred()

func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ")+label)
	if not ok: failures += 1

func _run() -> void:
	Cosmetics.save_path = "user://test_new_looks.json"
	Cosmetics.reset()
	for id: String in WINGS+["hook_rose_scythe"]:
		var entry: Dictionary = Cosmetics.item(id)
		check(Cosmetics.cosmetic_art_available(id) and Cosmetics.wardrobe_icon(id)!=null,"world, card and wardrobe art "+id)
		check(Cosmetics.chest_pool(int(entry.tier)).has(entry),"can be found in a Memory Chest "+id)
	var sheet := (load("res://art/parlour/world/hook_rose_scythe.png") as Texture2D).get_image()
	if sheet.is_compressed(): sheet.decompress()
	var cells: Vector2i = Cosmetics.cells("hook_rose_scythe")
	var cell := Vector2i(sheet.get_width()/cells.x,sheet.get_height()/cells.y)
	var cut := 0
	for view in cells.x*cells.y:
		var at := Vector2i(view%cells.x,view/cells.x)*cell
		for y in cell.y:
			if sheet.get_pixel(at.x,at.y+y).a>0.08 or sheet.get_pixel(at.x+cell.x-1,at.y+y).a>0.08: cut += 1
	check(cut==0,"no view of the scythe is cut off at its sides (%d)" % cut)
	# Every headpiece turns with her: bent round her head, or a model of its own.
	for entry: Dictionary in Cosmetics.CATALOG:
		if entry.slot!="headpiece" or not Cosmetics.cosmetic_art_available(entry.id): continue
		var id: String = entry.id
		if HeadWrap.has(id):
			var dims := Cosmetics.look_texture(id).get_size()
			check(HeadWrap.solid(id,dims).get_surface_count()>0 and HeadWrap.flat(id,dims,true).get_surface_count()>0,"goes round her head "+id)
		else:
			check(ResourceLoader.exists(Stage.HEAD_MODELS+id+".glb"),"has a model "+id)
	# Cards: a border of the rarity's own colour, and copies in two tints that look different.
	for tint in 2:
		Cosmetics.owned.append({"id":"glow_rose_spark","tier":0,"tint":tint,"wear":0,"shimmer":false,"roll_seed":1})
	var room: Control = load("res://rooms/seamstress.tscn").instantiate()
	add_child(room)
	await get_tree().process_frame
	room._open_shop(false)
	room._open_collection("")
	await get_tree().process_frame
	var colors := {}
	var tints := {}
	for card in room._cards.get_children():
		if not card.has_meta("cosmetic"): continue
		var id: String = str(card.get_meta("cosmetic"))
		var border := (card.get_node("Edge") as Panel).get_theme_stylebox("panel") as StyleBoxFlat
		if border!=null and not Cosmetics.item(id).is_empty(): colors[int(Cosmetics.item(id).tier)] = border.border_color
		if id=="glow_rose_spark": if int(card.get_meta("owned_index"))>=0: tints[(card.get_node("Tint") as Label).text] = (card.get_node("Icon") as CanvasItem).modulate
	check(colors.size()==5,"cards of all five rarities are shown (%d)" % colors.size())
	var apart := true
	for a in colors: for b in colors:
		if a!=b and colors[a].is_equal_approx(colors[b]): apart = false
	check(apart,"each rarity has a border of its own colour")
	check(tints.size()==2 and tints.Rose!=tints.Wine,"two tints of one look are told apart (%d)" % tints.size())
	room.queue_free()
	await get_tree().process_frame
	Cosmetics.reset()
	DirAccess.remove_absolute("user://test_new_looks.json")
	print("RESULT %d failures" % failures)
	await preload("res://tests/test_shutdown.gd").finish(self,failures)
