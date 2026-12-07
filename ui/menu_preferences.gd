extends RefCounted
const PATH := "user://presentation_settings.cfg"
const BUSES := ["Master","Music","SFX"]

static func _read() -> ConfigFile:
	var config := ConfigFile.new()
	config.load(PATH)
	return config

static func apply_audio() -> void:
	for name in BUSES:
		if AudioServer.get_bus_index(name)<0:
			AudioServer.add_bus()
			var index := AudioServer.bus_count-1
			AudioServer.set_bus_name(index,name)
			AudioServer.set_bus_send(index,"Master")
		_apply_bus(name,volume(name))

static func volume(name: String) -> float:
	return clampf(float(_read().get_value("audio",name,1.0)),0.0,1.0)

static func _apply_bus(name: String,value: float) -> void:
	var index := AudioServer.get_bus_index(name)
	if index<0:
		return
	AudioServer.set_bus_mute(index,value<=0.0)
	AudioServer.set_bus_volume_db(index,linear_to_db(maxf(value,0.001)))

static func preview_volume(name: String,value: float) -> void:
	if BUSES.has(name):
		_apply_bus(name,clampf(value,0.0,1.0))

static func set_volume(name: String,value: float) -> void:
	if not BUSES.has(name):
		return
	value = clampf(value,0.0,1.0)
	var config := _read()
	config.set_value("audio",name,value)
	config.save(PATH)
	_apply_bus(name,value)

static func tutorials() -> bool:
	return bool(_read().get_value("gameplay","tutorials",true))

static func set_tutorials(value: bool) -> void:
	var config := _read()
	config.set_value("gameplay","tutorials",value)
	config.save(PATH)
