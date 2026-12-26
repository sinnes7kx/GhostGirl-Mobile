class_name GhostTape
extends RefCounted
## Shareable, unranked visual recordings. Never execute data from a replay.
## 2: 8 x 8 sheets. Version 1 recordings (eight cells per animation) are converted when read.
const VERSION := 2
const ATLASES := preload("res://player/animation_atlases.gd")
const DIRECTORY := "user://ghost_races"
const RATE := 60
const STEP := 3
const MAX_TICKS := 15 * 60 * RATE
const MAX_BYTES := 4 * 1024 * 1024
const OLD_ANIMATIONS := ["hook_idle","hook_walk","spell_cast","hook_use","hook_swing","object_pickup","object_carry","object_throw","hook_jump","hook_release"]

static func _cells(animation: Variant, version: int) -> int:
	if not animation is String:
		return 0
	if version==1:
		return 8 if animation in ["idle","walk"] or (OLD_ANIMATIONS.has(ATLASES.base_of(animation)) and ATLASES.base_of(animation)!=animation) else 0
	var base: String = ATLASES.base_of(animation)
	return int(ATLASES.Sheets.CLIPS[base].count) if base!=animation and ATLASES.Sheets.CLIPS.has(base) else 0

## The same moment of the same action on today's sheets.
static func _upgrade(s: Array) -> Array:
	var name := str(s[3])
	var left := name.ends_with("_left")!=bool(s[6])
	var base: String = {"idle":"hook_idle","walk":"hook_walk"}.get(name,ATLASES.base_of(name))
	var count := int(ATLASES.Sheets.CLIPS[base].count)
	var shift: Vector2 = ATLASES.offset(-1 if left else 1)
	var size: float = ATLASES.ART_SCALE/(0.92 if name in ["idle","walk"] else 0.30)
	return [s[0],s[1],s[2],base+("_left" if left else "_right"),mini(count-1,roundi(float(s[4])*count/8.0)),s[5],left,shift.x,shift.y,clampf(float(s[9])*size,0.01,4.0),clampf(float(s[10])*size,0.01,4.0),s[11]]

static func number(value: Variant, low: float, high: float, whole: bool = false) -> bool:
	if not (value is int or value is float):
		return false
	var n := float(value)
	return is_finite(n) and n >= low and n <= high and (not whole or n == floor(n))

static func validate(value: Variant) -> Dictionary:
	if not value is Dictionary or not number(value.get("version"),1,VERSION,true) or not StopwatchRecords.ROOMS.has(value.get("room")):
		return {}
	if not number(value.get("ticks"),1,MAX_TICKS,true):
		return {}
	var samples: Variant = value.get("samples")
	if not samples is Array or samples.size()<2 or samples.size()>MAX_TICKS/STEP+2:
		return {}
	var version := int(value.version)
	var out: Array = []
	var prior := -1
	for s in samples:
		if not s is Array or s.size()!=12:
			return {}
		if not number(s[0],0,MAX_TICKS,true) or int(s[0])<=prior or (prior>=0 and int(s[0])-prior>STEP):
			return {}
		prior = int(s[0])
		if not number(s[1],-10000,10000) or not number(s[2],-10000,10000) or _cells(s[3],version)==0 or not number(s[4],0,_cells(s[3],version)-1,true) or not number(s[5],-8,8) or not s[6] is bool:
			return {}
		if not number(s[7],-500,500) or not number(s[8],-500,500) or not number(s[9],0.01,4) or not number(s[10],0.01,4) or not number(s[11],0,1):
			return {}
		out.append(_upgrade(s) if version==1 else s)
	if int(samples[0][0])!=0 or prior!=int(value.ticks):
		return {}
	return {"version":VERSION,"room":str(value.room),"ticks":int(value.ticks),"samples":out}

static func read(path: String) -> Dictionary:
	var file := FileAccess.open(path,FileAccess.READ)
	if file==null or file.get_length()<=0 or file.get_length()>MAX_BYTES:
		return {}
	var value: Variant = JSON.parse_string(file.get_as_text())
	var tape := validate(value)
	# A run through a room that has since been rebuilt no longer fits it.
	if tape.is_empty() or not number(value.get("layout",1),1,1000,true) or float(value.get("layout",1))!=_layout(tape.room):
		return {}
	return tape

static func _layout(room: String) -> float:
	return float(StopwatchRecords.LAYOUTS.get(room,1))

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
	var saved := tape.duplicate()
	saved["layout"] = _layout(tape.room)
	file.store_string(JSON.stringify(saved))
	var error := file.get_error()
	file.close()
	if error!=OK:
		return false
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(temp),ProjectSettings.globalize_path(path))==OK

static func milliseconds(ticks: int) -> int:
	return roundi(float(ticks)*1000.0/RATE)
