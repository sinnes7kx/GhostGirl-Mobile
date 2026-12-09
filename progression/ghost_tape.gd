class_name GhostTape
extends RefCounted
## Shareable, unranked visual recordings. Never execute data from a replay.
const VERSION := 1
const DIRECTORY := "user://ghost_races"
const RATE := 60
const STEP := 3
const MAX_TICKS := 15 * 60 * RATE
const MAX_BYTES := 4 * 1024 * 1024
const ANIMATIONS := ["idle","walk","hook_idle_right","hook_idle_left","hook_walk_right","hook_walk_left","spell_cast_right","spell_cast_left","hook_use_right","hook_use_left","hook_swing_right","hook_swing_left","object_pickup_right","object_pickup_left","object_carry_right","object_carry_left","object_throw_right","object_throw_left","hook_jump_right","hook_jump_left","hook_release_right","hook_release_left"]

static func number(value: Variant, low: float, high: float, whole: bool = false) -> bool:
	if not (value is int or value is float):
		return false
	var n := float(value)
	return is_finite(n) and n >= low and n <= high and (not whole or n == floor(n))

static func validate(value: Variant) -> Dictionary:
	if not value is Dictionary or value.get("version") != VERSION or not StopwatchRecords.ROOMS.has(value.get("room")):
		return {}
	if not number(value.get("ticks"),1,MAX_TICKS,true):
		return {}
	var samples: Variant = value.get("samples")
	if not samples is Array or samples.size()<2 or samples.size()>MAX_TICKS/STEP+2:
		return {}
	var prior := -1
	for s in samples:
		if not s is Array or s.size()!=12:
			return {}
		if not number(s[0],0,MAX_TICKS,true) or int(s[0])<=prior or (prior>=0 and int(s[0])-prior>STEP):
			return {}
		prior = int(s[0])
		if not number(s[1],-10000,10000) or not number(s[2],-10000,10000) or not ANIMATIONS.has(s[3]) or not number(s[4],0,7,true) or not number(s[5],-8,8) or not s[6] is bool:
			return {}
		if not number(s[7],-500,500) or not number(s[8],-500,500) or not number(s[9],0.01,4) or not number(s[10],0.01,4) or not number(s[11],0,1):
			return {}
	if int(samples[0][0])!=0 or prior!=int(value.ticks):
		return {}
	return {"version":VERSION,"room":str(value.room),"ticks":int(value.ticks),"samples":samples}

static func read(path: String) -> Dictionary:
	var file := FileAccess.open(path,FileAccess.READ)
	if file==null or file.get_length()<=0 or file.get_length()>MAX_BYTES:
		return {}
	return validate(JSON.parse_string(file.get_as_text()))

static func save_best(value: Dictionary, directory: String = DIRECTORY) -> bool:
	var tape := validate(value)
	if tape.is_empty():
		return false
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(directory))!=OK:
		return false
	var path := directory.path_join(str(tape.room)+".ghost.json")
	var old := read(path)
	if not old.is_empty() and int(old.ticks)<=int(tape.ticks):
		return false
	var temp := path+".tmp"
	var file := FileAccess.open(temp,FileAccess.WRITE)
	if file==null:
		return false
	file.store_string(JSON.stringify(tape))
	var error := file.get_error()
	file.close()
	if error!=OK:
		return false
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(temp),ProjectSettings.globalize_path(path))==OK

static func milliseconds(ticks: int) -> int:
	return roundi(float(ticks)*1000.0/RATE)
