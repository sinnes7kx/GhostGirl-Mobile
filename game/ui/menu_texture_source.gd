extends RefCounted
## Resolve the supplied original textures, not approximations. Imported
## resources take precedence; source images and the supplied archive also work
## when running in the editor before import or with an incorrectly nested pack.
const ROOT := "res://art/menu/"
const PACK := "GhostGirl_Living_Menu_Assets.zip"
const REQUIRED := {
	"exact_main":Vector2i(1672,941),
	"main_backdrop":Vector2i(1672,941),
	"menu_button":Vector2i(460,103),
	"portrait_approved":Vector2i(941,1672),
	"exact_pause":Vector2i(862,941),
	"exact_settings":Vector2i(810,941),
	"exact_wardrobe_live":Vector2i(1672,941),
	"exact_records":Vector2i(1022,986),
	"slider_rose":Vector2i(52,52),
	"slider_track":Vector2i(140,18),
	"slider_fill":Vector2i(140,18),
	"toggle_on":Vector2i(130,56),
	"toggle_off":Vector2i(130,56),
	"wardrobe_carousel_0":Vector2i(1185,420),
	"wardrobe_carousel_1":Vector2i(1185,420),
	"wardrobe_carousel_2":Vector2i(1185,420),
	"wardrobe_carousel_3":Vector2i(1185,420),
	"wardrobe_carousel_4":Vector2i(1185,420),
	"wardrobe_item_backing":Vector2i(250,253),
}
static var _cache: Dictionary = {}
static var _sources: Dictionary = {}
static var _archive_path := ""
static var _archive_checked := false

static func texture(name: String) -> Texture2D:
	if _cache.has(name):
		return _cache[name] as Texture2D
	var filename := name+".webp"
	var path := ROOT+filename
	var result: Texture2D
	if ResourceLoader.exists(path,"Texture2D"):
		result = load(path) as Texture2D
	if _valid(name,result):
		return _remember(name,result,path)
	for directory in [ROOT,"res://game/art/menu/","user://art/menu/","user://game/art/menu/"]:
		path = directory+filename
		result = texture_from_file(path)
		if _valid(name,result):
			return _remember(name,result,path+" (source)")
	var archive := _find_archive()
	if not archive.is_empty():
		var member := "game/art/menu/"+filename
		result = texture_from_archive(archive,member)
		if _valid(name,result):
			return _remember(name,result,archive+" :: "+member)
	return null

static func _valid(name: String,result: Texture2D) -> bool:
	return result!=null and (not REQUIRED.has(name) or Vector2i(result.get_size())==REQUIRED[name])

static func _remember(name: String,result: Texture2D,source: String) -> Texture2D:
	_cache[name] = result
	_sources[name] = source
	return result

static func source_of(name: String) -> String:
	return str(_sources.get(name,"missing"))

static func missing_required() -> PackedStringArray:
	var missing := PackedStringArray()
	for name: String in REQUIRED:
		if texture(name)==null:
			missing.append(name+".webp")
	return missing

static func texture_from_file(path: String) -> Texture2D:
	if not FileAccess.file_exists(path):
		return null
	return decode_webp(FileAccess.get_file_as_bytes(path))

static func decode_webp(bytes: PackedByteArray) -> Texture2D:
	if bytes.size()<12:
		return null
	var image := Image.new()
	if image.load_webp_from_buffer(bytes)!=OK or image.is_empty():
		return null
	return ImageTexture.create_from_image(image)

static func texture_from_archive(path: String,member: String) -> Texture2D:
	return decode_webp(archive_bytes(path,member))

static func archive_bytes(path: String,member: String) -> PackedByteArray:
	if not FileAccess.file_exists(path):
		return PackedByteArray()
	var zip := ZIPReader.new()
	if zip.open(path)!=OK:
		return PackedByteArray()
	var bytes := PackedByteArray()
	if zip.file_exists(member):
		bytes = zip.read_file(member)
	zip.close()
	return bytes

static func menu_sound(kind: String) -> AudioStream:
	if kind not in ["confirm","option","veil"]:
		return null
	var name := "menu_"+kind+".wav"
	var path := "res://audio/menu/"+name
	if ResourceLoader.exists(path,"AudioStream"):
		return load(path) as AudioStream
	for directory in ["res://audio/menu/","res://game/audio/menu/","user://audio/menu/","user://game/audio/menu/"]:
		path = directory+name
		if FileAccess.file_exists(path):
			return AudioStreamWAV.load_from_buffer(FileAccess.get_file_as_bytes(path))
	var archive := _find_archive()
	var bytes := archive_bytes(archive,"game/audio/menu/"+name) if not archive.is_empty() else PackedByteArray()
	if not bytes.is_empty():
		return AudioStreamWAV.load_from_buffer(bytes)
	return null

static func _find_archive() -> String:
	if _archive_checked:
		return _archive_path
	_archive_checked = true
	var root := ProjectSettings.globalize_path("res://").trim_suffix("/").trim_suffix("\\")
	var candidates := [root.path_join(PACK),root.get_base_dir().path_join(PACK),"user://"+PACK]
	if not OS.has_feature("editor"):
		candidates.append(OS.get_executable_path().get_base_dir().path_join(PACK))
	for path: String in candidates:
		if FileAccess.file_exists(path):
			_archive_path = path
			break
	return _archive_path
