class_name StopwatchRecords
extends RefCounted
## Local campaign records. Standard clears and qualified secret-route clears
## are independent; only the latter earn the four stopwatch tiers.
const SAVE_PATH := "user://stopwatch_records_v1.cfg"
const ROOMS := ["weighed_door","lantern_bride","checkerboard_sacristy","second_hand","moon_lock","long_chain","falling_weight","wandering_anchor","hall_of_reflections","moonwoven_passage","borrowed_light","ancient_reliquary","lucid_grove","lucid_beam_room","lucid_catapult_room","lucid_spore_room","spore_glasscap","spore_prism_sluice","spore_velvet_reversal","spore_mycelium_heart","lamplighters_loft"]
const PRACTICE_ROOMS: Array[String] = []
const LUCID_ROOMS := ["lucid_grove","lucid_beam_room","lucid_catapult_room","lucid_spore_room","spore_glasscap","spore_prism_sluice","spore_velvet_reversal","spore_mycelium_heart"]
const NAMES := ["The Weighed Door","Lantern Bride","Checkerboard Sacristy","Second Hand","Moon-lock Conservatory","The Long Chain","The Falling Weight","The Wandering Anchor","Hall of Reflections","Moonwoven Passage","Cathedral of Borrowed Light","Reliquary of Echoes","Beyond the Violet Veil","Echoes of Mycelium","The Amethyst Hollow","The Spore Sea","Glasscap Steps","Prism Sluice","Velvet Reversal","The Mycelium Heart","The Lamplighter's Loft"]
const SPORE_ROOMS := ["lucid_spore_room","spore_glasscap","spore_prism_sluice","spore_velvet_reversal","spore_mycelium_heart"]
const TIERS := ["Bronze","Silver","Gold","Rose Gold"]
const COLORS := [Color("bb8b63"),Color("c7c9db"),Color("dfbf77"),Color("d9a1a1")]
const TEXTURES := ["bronze","silver","gold","rose_gold"]
# Provisional per-room targets in seconds: Silver, Gold, Rose Gold.
# These are tuning data, never deadlines and never gate progression.
const TARGETS := [[85,55,35],[100,65,43],[120,78,52],[130,85,56],[150,100,65],[165,110,73],[150,95,60],[175,115,75],[280,180,120],[110,65,32],[150,95,62],[170,110,75],[180,115,75],[60,40,25],[75,50,30],[90,60,40],[88,58,39],[95,65,42],[100,70,44],[110,74,47],[150,100,65]]
# A rebuilt room gets a new layout number: old times no longer compare, so its
# best restarts, while the stopwatch already earned there is kept.
const LAYOUTS := {"weighed_door":2,"lantern_bride":3,"checkerboard_sacristy":3,"second_hand":2,"long_chain":2,"moonwoven_passage":2,"borrowed_light":2,"ancient_reliquary":2,"lucid_grove":2}
const DISPLAY_SLOTS := 6
const DECORATIONS := ["None","Lantern","Clockwork gear","Carved stone"]
const DECOR_PATHS := ["","res://art/clockwork_nave/lantern.png","res://art/clockwork_nave/background_cog.png","res://art/clockwork_nave/sacristy_stone.png"]
var path: String
var _config := ConfigFile.new()

func _init(save_path: String = SAVE_PATH) -> void:
	path = save_path
	_config.load(path)

static func tier_for(room: String,ms: int) -> int:
	var index := ROOMS.find(room)
	if index<0 or ms<=0:
		return -1
	var targets: Array = TARGETS[index]
	for i in range(2,-1,-1):
		if ms<=int(targets[i])*1000:
			return i+1
	return 0

static func format_time(ms: int) -> String:
	if ms<=0:
		return "—"
	return "%d:%06.3f" % [floori(float(ms)/60000.0),float(ms%60000)/1000.0]

static func texture_for(tier: int) -> Texture2D:
	if tier<0 or tier>=TIERS.size():
		return null
	return load("res://art/trophies/stopwatch_"+TEXTURES[tier]+".png") as Texture2D

static func tracks(room: String) -> bool:
	return ROOMS.has(room) or PRACTICE_ROOMS.has(room)

func entry(room: String) -> Dictionary:
	if not tracks(room):
		return {"best":0,"route_best":0,"tier":-1,"clears":0}
	var best := maxi(0,int(_config.get_value(room,"best",0)))
	var route_best := maxi(0,int(_config.get_value(room,"route_best",0)))
	var kept := clampi(int(_config.get_value(room,"kept_tier",-1)),-1,TIERS.size()-1)
	if int(_config.get_value(room,"layout",1))!=int(LAYOUTS.get(room,1)):
		kept = maxi(kept,tier_for(room,route_best))
		best = 0
		route_best = 0
	return {"best":best,"route_best":route_best,"tier":maxi(kept,tier_for(room,route_best)),"clears":maxi(0,int(_config.get_value(room,"clears",0)))}

func record_clear(room: String,ms: int,qualified: bool) -> Dictionary:
	if not tracks(room) or ms<=0:
		return {}
	var prior := entry(room)
	var best: int = ms if int(prior.best)==0 else mini(ms,int(prior.best))
	var route_best: int = int(prior.route_best)
	if qualified and ROOMS.has(room):
		route_best = ms if route_best==0 else mini(ms,route_best)
	_config.set_value(room,"best",best)
	_config.set_value(room,"route_best",route_best)
	_config.set_value(room,"clears",int(prior.clears)+1)
	_config.set_value(room,"layout",int(LAYOUTS.get(room,1)))
	_config.set_value(room,"kept_tier",int(prior.tier))
	var tier := maxi(int(prior.tier),tier_for(room,route_best))
	# Newly earned stopwatches automatically occupy the first empty display
	# slot if that room has not been placed already.
	if tier>=0 and int(prior.tier)<0 and not displayed_rooms().has(room):
		for slot in DISPLAY_SLOTS:
			if str(_config.get_value("display",str(slot),"")).is_empty():
				_config.set_value("display",str(slot),room)
				break
	_save()
	return entry(room)

func displayed_rooms() -> Array[String]:
	var result: Array[String] = []
	for slot in DISPLAY_SLOTS:
		var room := str(_config.get_value("display",str(slot),""))
		result.append(room if int(entry(room).tier)>=0 else "")
	return result

func place(room: String,slot: int) -> bool:
	if slot<0 or slot>=DISPLAY_SLOTS or (not room.is_empty() and int(entry(room).tier)<0):
		return false
	# Each physical trophy has one display position. Other slots remain free.
	if not room.is_empty():
		for i in DISPLAY_SLOTS:
			if str(_config.get_value("display",str(i),""))==room:
				_config.set_value("display",str(i),"")
	_config.set_value("display",str(slot),room)
	return _save()

func decoration(slot: int) -> int:
	return clampi(int(_config.get_value("decor",str(slot),0)),0,DECORATIONS.size()-1)

func set_decoration(slot: int,value: int) -> bool:
	if slot<0 or slot>1 or value<0 or value>=DECORATIONS.size():
		return false
	_config.set_value("decor",str(slot),value)
	return _save()

func _save() -> bool:
	if _config.save(path)!=OK:
		push_warning("Could not save local stopwatch records")
		return false
	return true


static func scene_path(room: String) -> String:
	if not ROOMS.has(room):
		return ""
	return "res://rooms/" + ("prototypes/" if LUCID_ROOMS.has(room) else "") + room + ".tscn"

static func next_scene(room: String) -> String:
	var index := ROOMS.find(room)
	if index >= 0 and index + 1 < ROOMS.size():
		return scene_path(ROOMS[index+1])
	return "res://ui/main_menu.tscn"

func resume_scene() -> String:
	for room: String in ROOMS:
		if int(entry(room).clears)==0:
			return scene_path(room)
	return scene_path(ROOMS[0])
