extends RefCounted
## Separate framed UI cards and transparent world sprites.
const WORLD := "res://art/parlour/world/"
const ICONS := "res://art/parlour/icons/"
const CLOCKWORK := "res://art/clockwork_nave/"
const PAINTED_IDS := ["hook_silver_thorn","hook_moonclasp","wings_pale_moth","wings_nocturne","trail_rose_petals","trail_moon_dust","glow_rose_spark","glow_pale_wisp"]
static var _cache: Dictionary = {}
static func png(path: String) -> Texture2D:
	if _cache.has(path):
		return _cache[path] as Texture2D
	var tex: Texture2D
	if ResourceLoader.exists(path,"Texture2D"):
		tex = load(path) as Texture2D
	if tex==null and FileAccess.file_exists(path):
		var pixels := Image.new()
		if pixels.load_png_from_buffer(FileAccess.get_file_as_bytes(path))==OK and not pixels.is_empty():
			tex = ImageTexture.create_from_image(pixels)
	if tex!=null:
		_cache[path] = tex
	return tex
static func world(id: String) -> Texture2D:
	return png(WORLD+id+".png")
static func icon(id: String) -> Texture2D:
	return png(ICONS+id+".png")
static func clockwork(id: String) -> Texture2D:
	return png(CLOCKWORK+id+".png")
static func missing_world() -> PackedStringArray:
	var missing := PackedStringArray()
	for id: String in PAINTED_IDS:
		if world(id)==null:
			missing.append(id)
	if clockwork("throwing_cog")==null:
		missing.append("throwing_cog")
	return missing
