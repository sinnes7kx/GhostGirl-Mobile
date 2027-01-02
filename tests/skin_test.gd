extends Node
## Her skins: chosen and changed back in the Wardrobe, saved, unknown to old saves, and never a loss of what is equipped.
const Atlases := preload("res://player/animation_atlases.gd")
const SAVE := "user://test_skin.json"
const LEGS := "two_legs"
const OWN := "dress_black_lace"      ## a dress only she has
## Everything made for her alone.
const HERS := [OWN,"shoes_violet_stripes","shoes_prism_stripes","shoes_rose_lace_boots"]
var failures := 0

func _ready() -> void:
	_run.call_deferred()

func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ")+label)
	if not ok: failures += 1

func frames(count: int) -> void:
	for i in count: await get_tree().process_frame

## What the sprite really shows.
func shown(item: CanvasItem, layer: String) -> Texture2D:
	return (item.material as ShaderMaterial).get_shader_parameter(layer) as Texture2D

func _card(hub: Control, id: String) -> Button:
	for card in hub._cards.get_children():
		if card.has_meta("cosmetic") and card.get_meta("cosmetic")==id: return card
	return null

func _run() -> void:
	Cosmetics.save_path = SAVE
	# a save from before there were skins
	var old := FileAccess.open(SAVE,FileAccess.WRITE)
	var piece := func(id: String) -> Dictionary:
		return {"id":id,"tier":int(Cosmetics.item(id).tier),"tint":0,"wear":0,"shimmer":false,"source":"earned","roll_seed":1,"code":"x"}
	var ids := ["dress_gothic","hair_bun","hook_soul_reaper","wings_pale_moth","crown_bramble_ruby","companion_little_reaper","trail_golden_hours"]
	ids = ids.filter(func(id: String) -> bool: return not Cosmetics.item(id).is_empty())
	var worn := {}
	for i in ids.size(): worn[Cosmetics.item(ids[i]).slot] = i
	old.store_string(JSON.stringify({"version":1,"owned":ids.map(piece),"equipped":worn,"thread":7,"rolls_since_rose":1,"rolls_since_moonlit":2,"total_rolls":3}))
	old.close()
	Cosmetics.load_game()
	check(Cosmetics.skin==LEGS and Cosmetics.owned.size()==ids.size() and Cosmetics.equipped.size()==worn.size() and Cosmetics.thread==7,"an old save loads whole and shows the main girl")
	Cosmetics.save_path = "user://no_such_save.json"
	Cosmetics.load_game()
	check(Cosmetics.skin==LEGS and Cosmetics.owned.is_empty(),"a new game starts as the main girl")
	Cosmetics.save_path = SAVE
	Cosmetics.load_game()
	Cosmetics.choose_skin("")
	Cosmetics.load_game()
	check(Cosmetics.skin=="","choosing the first girl is remembered")
	var before: Dictionary = Cosmetics.clothes_for(Cosmetics.equipped_look())
	check(before.outfit=="gothic" and before.hair=="hair/bun" and before.skin=="","in the dress and hair she wore")

	# in a room, switching both ways while it runs
	var room := (load("res://rooms/weighed_door.tscn") as PackedScene).instantiate()
	add_child(room)
	for i in 30: await get_tree().physics_frame
	var player: Player = room.get_node("Player")
	var sprite: AnimatedSprite2D = player._sprite
	var kept := Cosmetics.equipped.duplicate()
	check(Atlases.figure_of(sprite)=="gothic" and shown(sprite,"dress")==Atlases.texture("idle","dress","gothic"),"the room shows it")
	var head_first := Atlases.point(sprite,"head")
	Cosmetics.choose_skin(LEGS)
	await frames(3)
	check(Atlases.figure_of(sprite)==LEGS and shown(sprite,"other_body")==Atlases.texture("idle","body",LEGS) and shown(sprite,"dress")==Atlases.texture("idle","dress",LEGS) and shown(sprite,"hair")==Atlases.texture("idle","hair",LEGS),"the other skin is shown at once, in its own white dress and hair")
	check(shown(sprite,"tie")==null and not (sprite.material as ShaderMaterial).get_shader_parameter("use_shoes") and Atlases.dress_tint(sprite)==Color.WHITE,"nothing painted for the first girl is laid on her")
	check(Cosmetics.equipped==kept and Cosmetics.owned.size()==ids.size(),"all she had equipped stays equipped")
	check(Atlases.point(sprite,"head")!=head_first,"headpieces follow her own head")
	var twin: Dictionary = Atlases.clothes_of(sprite)
	check(twin.skin==LEGS,"an echo copies the skin")
	check(is_equal_approx(sprite.speed_scale,Atlases.length("hook_idle")/Atlases.length("hook_idle",LEGS)) and sprite.speed_scale<1.0,"she idles at her own pace")
	check(player._carry_rest_offset().is_equal_approx(preload("res://player/object_animation.gd").offset_for("object_rest",0.0,player.facing)),"what she carries stays where it was")
	var held = player._held_hook
	check(held._head!=null and is_equal_approx(held.strength(),smoothstep(0.35,0.7,float(Atlases.values(sprite,"grip")[3]))),"the equipped hook is in her hand")
	check(room.find_child("CosmeticAccessories",true,false)!=null and not Cosmetics.worn_instance("wings").is_empty(),"and her accessories are on")
	Cosmetics.load_game()
	check(Cosmetics.skin==LEGS and Cosmetics.equipped.size()==worn.size(),"the choice is saved")
	Cosmetics.choose_skin("")
	await frames(3)
	check(Cosmetics.clothes_for(Cosmetics.equipped_look())==before and Atlases.figure_of(sprite)=="gothic" and shown(sprite,"dress")==Atlases.texture("idle","dress","gothic") and is_equal_approx(sprite.speed_scale,1.0),"changing back brings dress and hair back")
	Cosmetics.choose_skin("nobody")
	check(Cosmetics.skin=="","an unknown skin is never chosen")
	# what was made for both: worn by each from her own sheets, in every move
	for entry: Dictionary in Cosmetics.CATALOG:
		var id: String = entry.id
		var own: String = Cosmetics.piece_set(id,LEGS)
		var fits: bool = Cosmetics.fits(id,{"skin":LEGS})
		if entry.slot not in Cosmetics.FITTED_SLOTS:
			check(fits,id+" goes with each")
			continue
		check(fits==(own=="" or Atlases.has_set(own)) and (Cosmetics.fits(id,{"skin":""})==(id not in HERS)),id+(" fits her" if fits else " is the first girl's"))
		var clothes: Dictionary = Cosmetics.clothes_for({entry.slot:{"id":id,"tint":1 if own=="" else 0},"skin":LEGS})
		if not fits:
			check(clothes.outfit=="" and clothes.hair=="" and clothes.shoes=="" and clothes.color==Color.WHITE,id+" is left off her")
			continue
		if own=="":
			check(clothes.skin==LEGS and clothes.color!=Color.WHITE,id+" colours her white dress")
			continue
		Atlases.prepare(clothes)
		Atlases.wear(sprite,clothes)
		var layer: String = {"dress":"dress","hairstyle":"hair","shoes":"body"}[entry.slot]
		if id=="hair_pigtails":
			layer = "tie"      # tied into her own long hair
		var right := true
		for base: String in Atlases.Sheets.CLIPS:
			Atlases.select(sprite,base,1)
			var sheet: String = Atlases.Sheets.CLIPS[base].sheet
			right = right and shown(sprite,"shoes" if layer=="body" else layer)==Atlases.texture(sheet,layer,own) and shown(sprite,"other_body")==Atlases.texture(sheet,"body",LEGS)
			right = right and (layer!="tie" or shown(sprite,"hair")==Atlases.texture(sheet,"hair",LEGS))
			right = right and Atlases.texture(sheet,layer,own).get_size()==Atlases.CELL*8.0 and Atlases.front_of(sprite,sheet)==Atlases.texture(sheet,"front",LEGS)
		check(right and Atlases.figure_of(sprite)==LEGS and Atlases.clothes_of(sprite)==clothes,id+" is worn by her in every move")
	for id: String in HERS:
		check(Cosmetics.fits(id,{"skin":LEGS}) and Cosmetics.cosmetic_art_available(id),id+" is hers")
		check(ResourceLoader.exists("res://art/parlour/wardrobe/"+id+".png"),id+" has an icon")
	# heels raise her and everything she carries; stockings do not
	Atlases.wear(sprite,{"skin":LEGS})
	Atlases.select(sprite,"hook_idle",1)
	var flat := [sprite.offset.y,Atlases.point(sprite,"head").y]
	Atlases.wear(sprite,{"skin":LEGS,"shoes":LEGS+"/shoes/ivory"})
	check(is_equal_approx(flat[0]-sprite.offset.y,Atlases.HEEL) and is_equal_approx(flat[1]-Atlases.point(sprite,"head").y,Atlases.HEEL*sprite.scale.y),"she stands on her heels")
	Atlases.wear(sprite,{"skin":LEGS,"shoes":LEGS+"/shoes/violet_stripes"})
	check(is_equal_approx(flat[0],sprite.offset.y),"stockings leave her feet on the floor")
	# a gown that brings only its dress leaves her own body and hair
	Atlases.wear(sprite,Cosmetics.clothes_for({"dress":{"id":OWN,"tint":0},"skin":LEGS}))
	Atlases.select(sprite,"hook_walk",1)
	check(shown(sprite,"dress")==Atlases.texture("walk","dress",LEGS+"/black_lace") and shown(sprite,"hair")==Atlases.texture("walk","hair",LEGS) and shown(sprite,"other_body")==Atlases.texture("walk","body",LEGS),"the gown goes over her own body and hair")
	var first: Dictionary = Cosmetics.clothes_for({"dress":{"id":OWN,"tint":0}})
	check(first.outfit=="" and first.color==Color.WHITE,"the first girl keeps her white dress")
	room.queue_free()
	await frames(2)

	# every clip of every skin
	for id: String in Atlases.SKINS:
		check(Atlases.has_set(id),id+" has all its sheets")
		var same := true
		for base: String in Atlases.Sheets.CLIPS:
			var a: Dictionary = Atlases.clip_of(base)
			var b: Dictionary = Atlases.clip_of(base,id)
			same = same and a.sheet==b.sheet and a.start==b.start and a.count==b.count and a.loop==b.loop and b.time.size()==b.count
			for kind: String in {"hands":2,"grip":4,"head":3,"back":3}:
				same = same and b[kind].size()==a[kind].size()
			for layer: String in ["body","dress","hair"]:
				same = same and Atlases.texture(a.sheet,layer,id).get_size()==Atlases.CELL*8.0
			for i: int in b.count:
				same = same and Atlases.frame_at(base,b.time[i],id)==i
		check(same,id+" fits every cell, point and clip")
	check(Atlases.length("idle_nails",LEGS)>7.0 and is_equal_approx(Atlases.length("idle_nails"),4.4),"only she takes her time over her nails")

	# in the Wardrobe
	var hub: Control = load("res://rooms/seamstress.tscn").instantiate()
	add_child(hub)
	await frames(2)
	hub._open_shop(false)
	hub._open_collection("skin")
	await frames(2)
	check(hub._cards.get_child_count()==Cosmetics.SKINS.size() and (_card(hub,"skin:").get_node("Mark") as Label).visible,"both skins are there from the start, the worn one marked")
	_card(hub,"skin:"+LEGS).pressed.emit()
	check(Cosmetics.skin=="" and hub._stage._figure==LEGS and hub._wear_button.text=="Choose" and not hub._wear_button.disabled and not hub._craft_button.visible and not hub._tint_picker.visible,"looking at a skin does not choose it")
	check(Atlases.figure_of(hub._mirror.body)==LEGS,"both mirrors show it")
	hub._stage.finish_loading()
	check(hub._stage.is_modelled()==ResourceLoader.exists(hub._stage.LEGGY) and hub._stage._painted.visible!=hub._stage.is_modelled(),"as its model exactly where that is installed, else painted")
	check(hub._stage.pieces.has("hook") and hub._stage.pieces.has("wings"),"with her hook and wings")
	hub._wear_button.pressed.emit()
	await frames(2)
	check(Cosmetics.skin==LEGS and hub._wear_button.text=="Chosen" and hub._wear_button.disabled and (_card(hub,"skin:"+LEGS).get_node("Mark") as Label).visible,"the button chooses it")
	hub._select_collection_filter("*")
	await frames(2)
	_card(hub,"dress_gothic").pressed.emit()
	check(hub._wear_button.disabled and hub._notice.text.begins_with(hub.UNFIT) and hub._stage._figure==LEGS and (_card(hub,"dress_gothic").get_node("Icon") as TextureRect).modulate.a<0.5,"a dress says that it does not fit and is not drawn on her")
	_card(hub,"hook_soul_reaper").pressed.emit()
	check(not hub._wear_button.disabled and hub._wear_button.text=="Take off","hooks go with both skins")
	_card(hub,OWN).pressed.emit()
	check(hub._stage._figure==LEGS and not hub._stage.is_modelled() and hub._notice.text.find(hub.UNFIT)<0 and hub._stage._girl.get_shader_parameter("dress")==Atlases.texture("idle","dress",LEGS+"/black_lace"),"a gown made for her is shown on her")
	hub._reset_preview()
	check(hub._notice.text==hub.WAITING,"what waits for the other skin is said")
	_card(hub,"skin:").pressed.emit()
	hub._wear_button.pressed.emit()
	await frames(2)
	check(Cosmetics.skin=="" and Cosmetics.equipped==kept and hub._stage._figure=="gothic","and back again, dressed as before")
	_card(hub,"dress_gothic").pressed.emit()
	check(hub._wear_button.text=="Take off" and not hub._wear_button.disabled,"where dresses can be changed")
	Cosmetics.reset()
	check(Cosmetics.skin=="","a fresh start is the first girl")
	print("RESULT %d failures" % failures)
	await preload("res://tests/test_shutdown.gd").finish(self,failures)
