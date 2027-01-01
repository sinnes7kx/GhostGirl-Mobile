extends "res://tests/cosmetic_motion_render_test.gd"
## Every hook, spell, headpiece, pair of wings and trail that can be found shows on its Wardrobe card, owned or not.
const NEW := [["hook_dark_matter","hook_reaper_crescent","hook_prism_aurora","hook_soul_reaper"],["glow_orrery","glow_void_rose","glow_prism_swirl"],
	["crown_bramble_ruby","horns_violet_reaper","horns_prism","clockwork_crown"],[],["trail_crimson_petals","trail_violet_petals","trail_prism_stardust","trail_golden_hours"]]

func _run() -> void:
	capture_dir = OS.get_environment("GHOST_GIRL_CAPTURE_DIR")
	if not capture_dir.is_empty(): DirAccess.make_dir_recursive_absolute(capture_dir)
	var cos := get_tree().root.get_node("Cosmetics")
	cos.save_path = "user://wardrobe_cards_fixture.json"
	cos.reset()
	var menu = load("res://ui/wardrobe_menu.tscn").instantiate()
	add_child(menu)
	check(menu.configure_texture(preload("res://ui/menu_art.gd").texture("exact_wardrobe_live")),"the painted Wardrobe is there")
	menu.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	menu.size = Vector2(1280,720)
	check(menu.is_visible_in_tree(),"and in view")
	var cards = menu.get_node("Carousel")
	check(cards.configure(menu,cos,func() -> void: pass,func() -> void: pass),"its cards are there")
	await frames(5)
	for category in 5:
		cards._select(category,0,false)
		var shown: Array[String] = []
		for value: int in cards._variants:
			if value<=cards.LOCKED:
				shown.append(str(cos.CATALOG[cards.LOCKED-value].id))
		for id: String in NEW[category]:
			check(id in shown,"on its card "+id)
			if id not in shown: continue
			cards._variant_position = cards._variants.find(cards.LOCKED-cos.CATALOG.find(cos.item(id)))
			cards._render_details()
			check(cards._icon.visible and cards._icon.texture!=null and cards._equip.disabled,"to look at, not to wear "+id)
			await frames(4)
			await capture("card_"+id)
	check(cos.owned.is_empty() and cos.equipped.is_empty(),"nothing was given away")
	print("RESULT %d failures" % failures)
	await preload("res://tests/test_shutdown.gd").finish(self,failures)
