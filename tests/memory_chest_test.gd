extends Node
## Memory Chests: earned once per source, saved at once, honest odds, and in the room itself one
## drops beside her, opens with her hand and gives its piece before she goes on.
const WATCHES := "user://chest_watches_test.cfg"
const RECORDS := "user://chest_records_test.cfg"
const WARDROBE := "user://chest_wardrobe_test.json"
var failures := 0
func _ready() -> void:
	_run.call_deferred()
func check(ok: bool,label: String) -> void:
	print(("PASS " if ok else "FAIL ")+label)
	if not ok:
		failures += 1
func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
func until(ready: Callable,limit: int = 600) -> bool:
	for i in limit:
		if ready.call():
			return true
		await get_tree().process_frame
	return false
func clean() -> void:
	for path in [WATCHES,RECORDS,WARDROBE]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
func fresh() -> void:
	Cosmetics.reset()
	Cosmetics.save_game()

func _rules() -> void:
	fresh()
	check(Cosmetics.check_chest_rewards(WATCHES,RECORDS).is_empty(),"a new player has no chests")
	var watches := ConfigFile.new()
	for i in 2:
		watches.set_value("watches",Cosmetics.SECRET_WATCH_IDS[i],true)
	watches.set_value("watches","unrelated",true)
	watches.save(WATCHES)
	check(Cosmetics.check_chest_rewards(WATCHES,RECORDS).is_empty(),"two watches are not enough, unknown ones do not count")
	check(Cosmetics.count_daily("2026-12-27") and not Cosmetics.count_daily("2026-12-27"),"the daily circuit gives one watch a day")
	check(Cosmetics.check_chest_rewards(WATCHES,RECORDS)==["watches:1"] and Cosmetics.check_chest_rewards(WATCHES,RECORDS).is_empty(),"the third watch brings one chest, once")
	var records := StopwatchRecords.new(RECORDS)
	for i in 5:
		records.record_clear(StopwatchRecords.ROOMS[i],25000,false)
	check(Cosmetics.check_chest_rewards(WATCHES,RECORDS).is_empty(),"five rooms are not a wing")
	records.record_clear(StopwatchRecords.ROOMS[5],25000,false)
	check(Cosmetics.check_chest_rewards(WATCHES,RECORDS)==["wing:clockwork"],"finishing the first wing brings one")
	records.record_clear(StopwatchRecords.ROOMS[5],20000,false)
	check(Cosmetics.check_chest_rewards(WATCHES,RECORDS).is_empty(),"finishing it again does not")
	Cosmetics.load_game()
	check(Cosmetics.chests==["watches:1","wing:clockwork"] and Cosmetics.daily_watches==1,"unopened chests are still there after a restart")
	var before := Cosmetics.owned.size()
	var got := Cosmetics.open_chest("watches:1")
	check(not got.is_empty() and Cosmetics.owned.size()==before+1 and Cosmetics.open_chest("watches:1").is_empty(),"a chest opens once")
	Cosmetics.load_game()
	check(Cosmetics.chests==["wing:clockwork"] and Cosmetics.has_seen(str(got.id)) and Cosmetics.check_chest_rewards(WATCHES,RECORDS).is_empty(),"its piece is saved and the chest does not come back")

func _odds() -> void:
	fresh()
	var odds := Cosmetics.current_odds()
	var total := 0.0
	for o in odds:
		total += o
	check(is_equal_approx(total,100.0),"shown odds add up to 100%")
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var counts := [0,0,0,0,0]
	var found := {}
	var wearable := true
	for i in 4000:
		# Without the pity guarantee, so that the shown odds are the ones measured.
		Cosmetics.rolls_since_rose = 0
		Cosmetics.rolls_since_moonlit = 0
		Cosmetics.owned.clear()
		var tier := Cosmetics._weighted(rng,Cosmetics.current_odds())
		counts[tier] += 1
		var pool := Cosmetics.chest_pool(tier)
		var entry: Dictionary = pool[rng.randi_range(0,pool.size()-1)]
		found[entry.id] = true
		wearable = wearable and Cosmetics.cosmetic_art_available(str(entry.id))
	var close := true
	for t in odds.size():
		close = close and absf(counts[t]/40.0-odds[t])<2.5
	check(Cosmetics.chest_pool(Cosmetics.Tier.FADED).size()>=10,"the commonest tier has at least ten different pieces to give")
	check(close,"what is rolled matches what is shown: %s" % [counts])
	var promised := Cosmetics.CATALOG.filter(func(entry: Dictionary) -> bool: return Cosmetics.unlock_requirement(entry).contains("find in a Memory Chest"))
	check(wearable and not promised.is_empty() and promised.all(func(entry: Dictionary) -> bool: return found.has(entry.id)),"every one of the %d pieces said to be in a chest really comes out of one" % promised.size())
	check(promised.any(func(entry: Dictionary) -> bool: return int(entry.tier)==Cosmetics.Tier.LACE),"lace pieces among them")
	Cosmetics._grant_achievement("tiara_frost","shortcut:second_hand")
	check(not Cosmetics.earn_chest("shortcut:second_hand"),"a surprise from before the chests is not given twice")

func _old_save() -> void:
	var f := FileAccess.open(WARDROBE,FileAccess.WRITE)
	f.store_string(JSON.stringify({"version":1,"owned":[{"id":"tiara_frost","tier":1,"tint":0,"wear":0,"shimmer":false,"source":"earned","roll_seed":0}],"equipped":{"headpiece":0},"thread":7,"rolls_since_rose":3,"rolls_since_moonlit":3,"total_rolls":3}))
	f.close()
	Cosmetics.load_game()
	check(Cosmetics.owned.size()==1 and Cosmetics.thread==7 and Cosmetics.equipped.has("headpiece") and Cosmetics.chests.is_empty(),"a save from before the chests loads unharmed")

func _leave_own_way() -> Room:
	var room := load("res://rooms/second_hand.tscn").instantiate() as Room
	get_tree().root.add_child(room)
	await frames(20)
	get_tree().current_scene = room
	room._on_exit()
	return room

func _in_the_room() -> void:
	fresh()
	Cosmetics._grant_achievement("dress_gothic","shortcut")
	var before := Cosmetics.owned.size()
	var room := await _leave_own_way()
	var hud := room.get_node("HUD")
	check(Cosmetics.chests==["shortcut:second_hand"] and Cosmetics.owned.size()==before,"out over the gate: a chest is hers, still closed")
	check(FileAccess.get_file_as_string(WARDROBE).contains("shortcut:second_hand"),"and saved before it even lands")
	check(await until(func() -> bool: return hud.chest_offer!=null and hud.chest_offer._asking),"it drops in the room and waits")
	var offer = hud.chest_offer
	var player := room.get_node("Player") as Player
	check(offer.chest.get_parent()==room and absf(offer.chest.position.x-player.position.x)<=101.0 and not offer.chest.is_open(),"closed, on the ground within her reach")
	check(offer.panel.visible and offer.panel.odds_text.contains("Lace") and Cosmetics.owned.size()==before,"the odds are shown before it is opened")
	await frames(60)
	check(offer._asking and not Controls.scene_veil.active,"the room waits for her")
	Input.action_press("hand")
	await frames(2)
	Input.action_release("hand")
	check(Cosmetics.chests.is_empty() and Cosmetics.owned.size()==before+1,"her hand opens it and the piece is hers")
	check(await until(func() -> bool: return is_instance_valid(offer.card)),"the lid opens and the piece is shown")
	check(offer.chest.is_open() and offer.card.item_id==str(Cosmetics.owned[-1].id),"the piece shown is the piece she got")
	offer.card._choose(true)
	check(int(Cosmetics.equipped.get(Cosmetics.item(offer.card.item_id).slot,-1))==Cosmetics.owned.size()-1,"and can be worn at once")
	check(await until(func() -> bool: return Controls.scene_veil.active),"then she goes on to the next room")
	await until(func() -> bool: return not Controls.scene_veil.active)
	var next := get_tree().current_scene
	get_tree().current_scene = self
	if next!=self and is_instance_valid(next):
		next.queue_free()
	await frames(4)

func _in_the_parlour() -> void:
	fresh()
	Cosmetics.earn_chest("watches:1")
	Cosmetics.earn_chest("wing:clockwork")
	Cosmetics.earn_chest("watches:2")
	var hub = load("res://rooms/seamstress.tscn").instantiate()
	add_child(hub)
	await frames(3)
	check(hub._chest_nav.text.contains("3"),"the Parlour counts the chests that wait")
	hub._open_chests()
	hub._open_chests()
	check(hub.find_children("ChestOffer*","",false,false).size()==1,"pressing twice does not start twice")
	var offer = hub._chest_offer
	for i in 2:
		check(await until(func() -> bool: return offer._asking),"chest %d of several lands" % (i+1))
		offer.open()
		offer.open()
		check(Cosmetics.chests.size()==2-i,"one opens at a time")
		await until(func() -> bool: return is_instance_valid(offer.card) and not offer.card._done)
		offer.card._choose(false)
		await until(func() -> bool: return not is_instance_valid(offer.card))
	await until(func() -> bool: return offer._asking)
	offer.panel.keep_button.pressed.emit()
	await frames(3)
	check(Cosmetics.chests==["watches:2"] and hub._chest_nav.text.contains("1") and not is_instance_valid(offer),"the last one is saved for later")
	Cosmetics.chests.clear()
	hub._open_chests()
	check(is_instance_valid(hub._chest_note) and not is_instance_valid(hub._chest_offer),"with none waiting it says how to earn one")
	# A second copy of a look is announced as such and becomes Thread.
	var twin := {"id":"tiara_frost","tier":1,"tint":0,"wear":0,"shimmer":false,"duplicate":true}
	var card = preload("res://ui/new_item.gd").new("tiara_frost",Cosmetics.describe_find(twin),twin)
	add_child(card)
	check(card.note.contains("+2 Thread") and not card.wear_button.visible and card.keep_button.has_focus(),"a duplicate says what it became")
	card.queue_free()
	hub.queue_free()
	await frames(3)

func _run() -> void:
	Cosmetics.save_path = WARDROBE
	clean()
	_rules()
	_odds()
	_old_save()
	await _in_the_room()
	await _in_the_parlour()
	clean()
	print("RESULT %d failures" % failures)
	await preload("res://tests/test_shutdown.gd").finish(self,failures)
