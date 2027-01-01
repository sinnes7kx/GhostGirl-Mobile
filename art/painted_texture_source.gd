extends RefCounted
## Separate framed UI cards and transparent world sprites.
const WORLD := "res://art/parlour/world/"
const ICONS := "res://art/parlour/icons/"
const CLOCKWORK := "res://art/clockwork_nave/"
const PAINTED_IDS := ["hook_silver_thorn","hook_moonclasp","wings_pale_moth","wings_nocturne","trail_rose_petals","trail_moon_dust","glow_rose_spark","glow_pale_wisp","halo_thorn","halo_moon","companion_pale_moth","companion_rose_wisp","veil_black_lace", "halo_ink_spore", "trail_jade_pollen", "companion_lantern_slug", "halo_jade_caps", "companion_vesper_moth", "trail_ember_spores",
	"tiara_moon_pearl", "halo_crescent_stars", "horns_silver_imp", "comb_black_rose", "bow_moon_satin",
	"hook_dark_matter", "hook_reaper_crescent", "hook_prism_aurora", "glow_orrery", "glow_void_rose", "glow_prism_swirl", "companion_lantern_moth", "companion_clockwork_owl", "companion_violet_butterfly", "companion_prism_butterfly",
	"crown_bramble_ruby", "horns_violet_reaper", "horns_prism", "clockwork_crown", "trail_crimson_petals", "trail_violet_petals", "trail_prism_stardust", "trail_golden_hours",
	"hook_soul_reaper", "hook_rose_scythe", "wings_black_lace", "wings_rose_petal", "wings_frost", "wings_clockwork", "wings_stained_glass", "companion_little_reaper"]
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
static func available(id: String) -> bool:
	return world(id)!=null and icon(id)!=null

static func missing_cosmetics() -> PackedStringArray:
	var missing := PackedStringArray()
	for id: String in PAINTED_IDS:
		if not available(id):
			missing.append(id)
	return missing

static func missing_world() -> PackedStringArray:
	var missing := PackedStringArray()
	for id: String in PAINTED_IDS:
		if world(id)==null:
			missing.append(id)
	if clockwork("throwing_cog")==null:
		missing.append("throwing_cog")
	return missing

## The pieces of a trail that has several of them, side by side in its picture.
static func pieces(id: String) -> Array[Texture2D]:
	var strip := world(id)
	var out: Array[Texture2D] = []
	if strip==null:
		return out
	var side := strip.get_height()
	for i in int(strip.get_width()/float(side)):
		var one := AtlasTexture.new()
		one.atlas = strip
		one.region = Rect2(i*side,0,side,side)
		out.append(one)
	return out

## Isolate real painted particle motifs once, without re-drawing the source.
## The source packs contain a single main petal and a few stray edge flecks,
## and a whole moon-dust ribbon. Don't emit the entire ribbon as each mote.
static func particle(id: String) -> Texture2D:
	var key := "particle:"+id
	if _cache.has(key):
		return _cache[key] as Texture2D
	var source := world(id)
	if source==null:
		return null
	var pixels := source.get_image()
	if pixels==null or (pixels.is_compressed() and pixels.decompress()!=OK):
		return source
	pixels.convert(Image.FORMAT_RGBA8)
	var crop: Image
	if id=="trail_rose_petals" and pixels.get_size()==Vector2i(192,192):
		crop = pixels.get_region(Rect2i(5,46,172,99))
		for y in range(14):
			for x in range(151,172):
				var ink := crop.get_pixel(x,y)
				ink.a *= 1.0-smoothstep(151.0,155.0,float(x))*(1.0-smoothstep(9.0,13.0,float(y)))
				crop.set_pixel(x,y,ink)
	elif id=="trail_moon_dust" and pixels.get_size()==Vector2i(256,256):
		# Isolated star near (168,27), not the large curved nebula.
		crop = pixels.get_region(Rect2i(144,3,48,48))
		for y in crop.get_height():
			for x in crop.get_width():
				var ink := crop.get_pixel(x,y)
				# The nebula's haze fills the whole cut; a round fade leaves the star and its glow without a square.
				ink.a *= 1.0-smoothstep(5.0,21.0,Vector2(x-24.0,y-23.5).length())
				crop.set_pixel(x,y,ink)
	else:
		return source
	var result := ImageTexture.create_from_image(crop)
	_cache[key] = result
	return result
