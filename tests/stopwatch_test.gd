extends Node
var failures := 0
func check(ok: bool,label: String) -> void:
	print(("PASS " if ok else "FAIL ")+label)
	if not ok:
		failures += 1
func _ready() -> void:
	_run.call_deferred()
func _run() -> void:
	var path := "user://test_stopwatches.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var records := StopwatchRecords.new(path)
	var plain := records.record_clear("weighed_door",25000,false)
	check(plain.best==25000 and plain.tier==-1,"ordinary clear records PB but earns no stopwatch")
	var bronze := records.record_clear("weighed_door",100000,true)
	check(bronze.tier==0 and bronze.best==25000 and bronze.route_best==100000,"secret route earns bronze independently of general PB")
	check(records.record_clear("weighed_door",70000,true).tier==1,"silver route threshold")
	check(records.record_clear("weighed_door",50000,true).tier==2,"gold route threshold")
	check(records.record_clear("weighed_door",32000,true).tier==3,"rose gold route threshold")
	check(records.record_clear("weighed_door",20000,false).tier==3 and records.entry("weighed_door").best==20000,"ordinary faster PB does not replace qualified route time")
	check(records.record_clear("weighed_door",180000,true).route_best==32000,"slower route cannot demote trophy")
	check(not records.place("lantern_bride",1),"cannot display an unearned trophy")
	check(records.place("weighed_door",3) and records.set_decoration(1,2),"display and decoration editable")
	var reloaded := StopwatchRecords.new(path)
	check(reloaded.entry("weighed_door").tier==3 and reloaded.entry("weighed_door").best==20000,"personal record and trophy persist")
	check(reloaded.displayed_rooms()[3]=="weighed_door" and reloaded.displayed_rooms()[0]=="" and reloaded.decoration(1)==2,"one trophy per display and persistent decorations")
	check(reloaded.record_clear("daily_moon_circuit",5000,true).is_empty(),"daily results do not affect campaign trophies")
	var practice := reloaded.record_clear("lucid_spore_room",16000,false)
	check(practice.best==16000 and practice.tier==-1,"Spore Sea tracks a best time without a campaign trophy")
	reloaded.record_clear("lucid_spore_room",17000,false)
	check(StopwatchRecords.new(path).entry("lucid_spore_room").best==16000,"Spore Sea best survives a slower attempt and reload")
	# A room rebuilt since the record was set: medal kept, times restart.
	var old := ConfigFile.new()
	old.load(path)
	for pair in [["best",40000],["route_best",51000],["clears",4]]:
		old.set_value("checkerboard_sacristy",pair[0],pair[1])
	old.save(path)
	var rebuilt := StopwatchRecords.new(path)
	var before := rebuilt.entry("checkerboard_sacristy")
	check(before.tier==3 and before.best==0 and before.route_best==0 and before.clears==4,"rebuilt room keeps its stopwatch and restarts its times")
	rebuilt.record_clear("checkerboard_sacristy",110000,true)
	var after := StopwatchRecords.new(path).entry("checkerboard_sacristy")
	check(after.tier==3 and after.best==110000 and after.route_best==110000 and after.clears==5,"first new clear sets a new best without demoting the stopwatch")
	reloaded = rebuilt
	for tier in 4:
		var texture := StopwatchRecords.texture_for(tier)
		check(texture!=null and texture.get_width()>0,"imported "+StopwatchRecords.TIERS[tier]+" stopwatch artwork")
	var hub := load("res://rooms/seamstress.tscn").instantiate() as Control
	add_child(hub)
	await get_tree().process_frame
	hub._records = reloaded
	hub._refresh_display()
	hub._refresh_record_rows()
	check(hub._display_pieces[3].visible and hub._display_pieces[3].texture!=null,"earned trophy appears in chosen hub display slot")
	check(hub._decoration_pieces[1].visible and hub._record_rows.get_child_count()==StopwatchRecords.ROOMS.size()+2,"hub has saved decorations and all campaign room records")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("RESULT %d failures" % failures)
	await preload("res://tests/test_shutdown.gd").finish(self,failures)
