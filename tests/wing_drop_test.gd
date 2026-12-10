extends Node
const Wardrobe := preload("res://autoload/cosmetics.gd")
var failures := 0
func _ready() -> void:
	_run.call_deferred()
func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ")+label)
	if not ok:
		failures += 1
func _run() -> void:
	var wardrobe := Wardrobe.new()
	wardrobe.save_path = "user://achievement_wardrobe_test.json"
	var watch_path := "user://achievement_watch_test.cfg"
	var record_path := "user://achievement_records_test.cfg"
	for path in [wardrobe.save_path,watch_path,record_path]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var watches := ConfigFile.new()
	var records := StopwatchRecords.new(record_path)
	check(wardrobe.check_secret_wing_rewards(watch_path).is_empty() and wardrobe.check_prestige_reward(record_path).is_empty(),"fresh save grants nothing")
	check(not wardrobe.items_of_tier(Wardrobe.Tier.LACE).has(wardrobe.item("wings_pale_moth")) and not wardrobe.items_of_tier(Wardrobe.Tier.ROSE).has(wardrobe.item("wings_nocturne")),"wings excluded from random rolls")
	check(not wardrobe.items_of_tier(Wardrobe.Tier.MOONLIT).has(wardrobe.item(Wardrobe.PRESTIGE_HOOK)),"prestige excluded from random rolls")
	watches.set_value("watches","unrelated_daily",true)
	watches.save(watch_path)
	check(wardrobe.check_secret_wing_rewards(watch_path).is_empty(),"noncampaign secrets excluded")
	watches.set_value("watches",Wardrobe.SECRET_WATCH_IDS[0],true)
	watches.save(watch_path)
	var rewards := wardrobe.check_secret_wing_rewards(watch_path)
	check(rewards.size()==1 and wardrobe.has_seen("wings_pale_moth") and not wardrobe.has_seen("wings_nocturne"),"first campaign secret earns Pale Moth")
	check(wardrobe.check_secret_wing_rewards(watch_path).is_empty() and wardrobe.owned.size()==1,"repeated secret does not duplicate reward")
	for i in range(1,6):
		watches.set_value("watches",Wardrobe.SECRET_WATCH_IDS[i],true)
	watches.save(watch_path)
	rewards = wardrobe.check_secret_wing_rewards(watch_path)
	check(rewards.size()==1 and wardrobe.has_seen("wings_nocturne"),"six distinct secrets earn Nocturne")
	check(wardrobe.equipped.is_empty() and wardrobe.total_rolls==0 and wardrobe.thread==0,"earned rewards do not auto-equip or change chest pity")
	for i in 3:
		records.record_clear(StopwatchRecords.ROOMS[i],1000,false)
	check(wardrobe.check_prestige_reward(record_path).is_empty(),"fast ordinary clears do not earn prestige")
	for i in 2:
		records.record_clear(StopwatchRecords.ROOMS[i],1000,true)
	records.record_clear(StopwatchRecords.ROOMS[0],900,true)
	check(wardrobe.check_prestige_reward(record_path).is_empty(),"two distinct Rose Gold trophies and repeated clear are insufficient")
	records.record_clear(StopwatchRecords.ROOMS[2],1000,true)
	var prestige := wardrobe.check_prestige_reward(record_path)
	check(prestige.get("id","")==Wardrobe.PRESTIGE_HOOK and prestige.get("source","")=="rose_gold_trophies","third distinct Rose Gold trophy earns Laureate")
	check(wardrobe.check_prestige_reward(record_path).is_empty() and wardrobe.owned.size()==3,"prestige is idempotent")
	wardrobe.thread = 9999
	check(not wardrobe.craft(Wardrobe.PRESTIGE_HOOK,0),"prestige cannot be crafted")
	wardrobe.equip(2)
	wardrobe.load_game()
	var look := wardrobe.hook_appearance()
	check(wardrobe.has_seen("wings_pale_moth") and wardrobe.has_seen("wings_nocturne") and wardrobe.worn_instance("hook").id==Wardrobe.PRESTIGE_HOOK,"achievement ownership and equipped index survive reload")
	check(look.head==wardrobe.look_texture("hook_moonclasp") and look.chain==Color("e6ab9a") and look.head_tint==Color("e6ab9a"),"prestige reuses real Moonclasp painting with dedicated rose-gold tint")
	check(wardrobe.wearable_texture("wings_pale_moth")!=null and wardrobe.wearable_texture("wings_nocturne")!=null,"real wing art available")
	# Older random-drop ownership is preserved: there is no replacement or revocation.
	wardrobe.owned[0]["source"] = "campaign_drop"
	wardrobe.save_game()
	wardrobe.load_game()
	check(wardrobe.owned[0].source=="campaign_drop" and wardrobe.check_secret_wing_rewards(watch_path).is_empty(),"legacy earned wing remains owned without duplicate grant")
	wardrobe.free()
	for path in ["user://achievement_wardrobe_test.json",watch_path,record_path]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("RESULT %d failures" % failures)
	await preload("res://tests/test_shutdown.gd").finish(self,failures)
