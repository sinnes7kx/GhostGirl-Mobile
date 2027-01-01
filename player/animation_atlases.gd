extends RefCounted
## Ghost Girl's 8 x 8 sprite sheets. Every sheet exists once per layer (body, dress,
## hair) with identical cells; the body layer is the sprite's texture and a small
## shader lays the other two over it, so a dress or hairstyle can be swapped alone.
## All cells face right; facing left mirrors the picture around her feet.
const Sheets = preload("res://player/ghost_girl_sheets.gd")
const TwoLegs = preload("res://player/ghost_girl_two_legs_sheets.gd")
const LAYERS := preload("res://player/ghost_girl_layers.gdshader")
const DIR := "res://art/player/girl/"
const CELL := Sheets.CELL
const COLUMNS := 8
const ORIGIN := Sheets.ORIGIN      ## her feet inside a cell
const ART_SCALE := Sheets.SCALE
## Skins: other figures with sheets of their own in DIR/<skin>/, the same cells, and their own points and clip lengths.
const SKINS := {"two_legs": TwoLegs.CLIPS}
static var _textures: Dictionary = {}
static var _complete: Dictionary = {}

static func build() -> SpriteFrames:
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	for base: String in Sheets.CLIPS:
		var clip: Dictionary = Sheets.CLIPS[base]
		var tex := texture(clip.sheet, "body")
		var speed := float(clip.count) / float(clip.length)
		for suffix in ["_right", "_left"]:
			var name: String = base + suffix
			frames.add_animation(name)
			frames.set_animation_loop(name, clip.loop)
			frames.set_animation_speed(name, speed)
			for i: int in clip.count:
				var atlas := AtlasTexture.new()
				atlas.atlas = tex
				atlas.region = region(base, i)
				atlas.filter_clip = true
				var next: float = clip.time[i + 1] if i + 1 < clip.count else clip.length
				frames.add_frame(name, atlas, maxf(0.05, (next - clip.time[i]) * speed))
	return frames

## `set_name` is "" for her white dress, an outfit ("patchwork"), a skin ("two_legs") or a hairstyle ("hair/pigtails").
static func texture(sheet: String, layer: String, set_name: String = "") -> Texture2D:
	var path := DIR + (set_name + "/" if set_name != "" else "") + sheet + "_" + layer + ".png"
	if not _textures.has(path):
		_textures[path] = load(path) if ResourceLoader.exists(path) else null
	return _textures[path] as Texture2D

## Whether every sheet of an outfit or hairstyle is installed.
static func has_set(set_name: String) -> bool:
	# Asked for every frame by whoever draws her, so the files are only looked for once.
	if not _complete.has(set_name):
		_complete[set_name] = _find_set(set_name)
	return _complete[set_name]

static func _find_set(set_name: String) -> bool:
	var styled := set_name.begins_with("hair/")
	for base: String in Sheets.CLIPS:
		var there := 0
		for layer: String in ["hair", "tie"] if styled else ["body", "dress", "hair"]:
			there += int(ResourceLoader.exists(DIR + set_name + "/" + String(Sheets.CLIPS[base].sheet) + "_" + layer + ".png"))
		if there < (1 if styled else 3):
			return false
	return true

## Her hair on one sheet: a hairstyle with a `hair` layer of its own takes the place of her long hair,
## one with only a `tie` layer is tied into it.
static func locks(sheet: String, outfit: String, hair: String) -> Texture2D:
	var own := texture(sheet, "hair", hair) if hair != "" else null
	return own if own != null else texture(sheet, "hair", outfit)

## The set that shows her body: a skin's, else the one an outfit brings along, else "", her own.
static func figure(clothes: Dictionary) -> String:
	var skin := String(clothes.get("skin", ""))
	return skin if skin != "" else String(clothes.get("outfit", ""))

static func figure_of(item: CanvasItem) -> String:
	return figure({"outfit": item.get_meta("girl_outfit", ""), "skin": item.get_meta("girl_skin", "")})

## One clip as that figure plays it. Cells are the same for every figure; points and seconds may not be.
static func clip_of(base: String, set_name: String = "") -> Dictionary:
	return (SKINS.get(set_name, Sheets.CLIPS) as Dictionary)[base]

## Load everything she wears before she moves and let go of what she took off.
static func prepare(clothes: Dictionary) -> void:
	var worn := [figure(clothes), String(clothes.get("hair", ""))]
	for path: String in _textures.keys():
		var set_name := path.trim_prefix(DIR).get_base_dir()
		if set_name != "" and set_name not in worn:
			_textures.erase(path)
	for base: String in Sheets.CLIPS:
		var sheet: String = Sheets.CLIPS[base].sheet
		for layer in ["body", "dress", "front"]:
			texture(sheet, layer, worn[0])
		locks(sheet, worn[0], worn[1])
		if worn[1] != "":
			texture(sheet, "tie", worn[1])

static func region(base: String, frame: int) -> Rect2:
	var cell: int = int(Sheets.CLIPS[base].start) + frame 
	return Rect2(Vector2(cell % COLUMNS, cell / COLUMNS) * CELL, CELL) 

static func base_of(animation: String) -> String:
	return animation.trim_suffix("_right").trim_suffix("_left")

static func length(base: String, set_name: String = "") -> float:
	return clip_of(base, set_name).length

## frames.tres holds her own timing; a skin that takes longer over a clip plays it slower.
static func pace(sprite: AnimatedSprite2D) -> float:
	var base := base_of(sprite.animation)
	return length(base) / length(base, figure_of(sprite)) if Sheets.CLIPS.has(base) else 1.0

## The cell shown `seconds` into a clip. Cells are closer together where she moves fast.
static func frame_at(base: String, seconds: float, set_name: String = "") -> int:
	var clip := clip_of(base, set_name)
	var at := fposmod(seconds, clip.length) if clip.loop else seconds
	return clampi((clip.time as Array).bsearch(at + 0.0005, false) - 1, 0, int(clip.count) - 1)

static func offset(direction: int) -> Vector2:
	var at := CELL * 0.5 - ORIGIN
	return Vector2(-at.x, at.y) if direction < 0 else at

## Choose an animation and facing. Returns whether the requested one exists; if not she idles.
static func select(sprite: AnimatedSprite2D, base: String, direction: int, speed: float = 1.0, manual: bool = false) -> bool:
	var found := Sheets.CLIPS.has(base)
	if not found:
		base = "hook_idle"
	var name := base + ("_left" if direction < 0 else "_right")
	if not sprite.sprite_frames.has_animation(name):
		return false
	sprite.flip_h = direction < 0
	sprite.scale = Vector2.ONE * ART_SCALE
	sprite.offset = offset(direction)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if manual:
		if sprite.animation != name:
			sprite.animation = name
		sprite.pause()
	elif sprite.animation != name or not sprite.is_playing():
		sprite.play(name)
	sprite.speed_scale = speed * pace(sprite)
	dress(sprite, base)
	return found

## Show one moment of a clip; whoever calls owns the clock.
static func pose(sprite: AnimatedSprite2D, base: String, direction: int, seconds: float) -> void:
	select(sprite, base, direction, 1.0, true)
	sprite.set_frame_and_progress(frame_at(base, seconds, figure_of(sprite)), 0.0)

## A distance-driven cycle: she advances only as far as she really travels.
static func gait(sprite: AnimatedSprite2D, base: String, direction: int, phase: float) -> void:
	pose(sprite, base, direction, fposmod(phase, 1.0) * length(base, figure_of(sprite)))

# ---------------------------------------------------------------------------- layers

static func _material(item: CanvasItem) -> ShaderMaterial:
	if not item.has_meta("girl_layers"):
		var own := ShaderMaterial.new()
		own.shader = LAYERS
		own.set_shader_parameter("cell", CELL)
		item.material = own
		item.set_meta("girl_layers", "")
	return item.material as ShaderMaterial

## Lay the dress and hair belonging to `base` over whatever shows her body.
static func dress(item: CanvasItem, base: String) -> void:
	var own := _material(item)
	var sheet: String = Sheets.CLIPS[base].sheet
	if item.get_meta("girl_layers") == sheet:
		return
	item.set_meta("girl_layers", sheet)
	var outfit := figure_of(item)
	var hair: String = item.get_meta("girl_hair", "")
	own.set_shader_parameter("dress", texture(sheet, "dress", outfit))
	own.set_shader_parameter("hair", locks(sheet, outfit, hair))
	own.set_shader_parameter("use_other_body", outfit != "")
	own.set_shader_parameter("other_body", texture(sheet, "body", outfit) if outfit != "" else null)
	own.set_shader_parameter("tie", texture(sheet, "tie", hair) if hair != "" else null)
	# Sheets without shoes of their own yet show her barefoot.
	var shoes: String = item.get_meta("girl_shoes", "")
	var shod := texture(sheet, "body", shoes) if shoes != "" else null
	own.set_shader_parameter("shoes", shod)
	own.set_shader_parameter("use_shoes", shod != null)

## Put on what Cosmetics.clothes() describes: outfit, hair and the dress colour.
static func wear(item: CanvasItem, clothes: Dictionary) -> void:
	tint_dress(item, clothes.get("color", Color.WHITE))
	var outfit := String(clothes.get("outfit", ""))
	var hair := String(clothes.get("hair", ""))
	var shoes := String(clothes.get("shoes", ""))
	var skin := String(clothes.get("skin", ""))
	if item.get_meta("girl_skin", "") == skin and item.get_meta("girl_outfit", "") == outfit and item.get_meta("girl_hair", "") == hair and item.get_meta("girl_shoes", "") == shoes:
		return
	item.set_meta("girl_outfit", outfit)
	item.set_meta("girl_hair", hair)
	item.set_meta("girl_shoes", shoes)
	item.set_meta("girl_skin", skin)
	if item is AnimatedSprite2D:
		(item as AnimatedSprite2D).speed_scale = pace(item)
	var sheet: String = item.get_meta("girl_layers")
	item.set_meta("girl_layers", "")
	for base: String in Sheets.CLIPS:
		if Sheets.CLIPS[base].sheet == sheet:
			dress(item, base)
			break

static func clothes_of(item: CanvasItem) -> Dictionary:
	return {"outfit": item.get_meta("girl_outfit", ""), "hair": item.get_meta("girl_hair", ""), "shoes": item.get_meta("girl_shoes", ""), "skin": item.get_meta("girl_skin", ""), "color": dress_tint(item)}

static func tint_dress(item: CanvasItem, color: Color) -> void:
	_material(item).set_shader_parameter("dress_color", color)

static func dress_tint(item: CanvasItem) -> Color:
	var value: Variant = _material(item).get_shader_parameter("dress_color")
	return value if value is Color else Color.WHITE

## A plain Sprite2D showing one cell, for echoes, reflections and race ghosts.
static func show_cell(sprite: Sprite2D, frames: SpriteFrames, animation: StringName, frame: int) -> bool:
	if frames == null or not frames.has_animation(animation):
		return false
	sprite.texture = frames.get_frame_texture(animation, clampi(frame, 0, frames.get_frame_count(animation) - 1))
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	dress(sprite, base_of(animation))
	return true

# ---------------------------------------------------------------------------- attachment points

## All numbers of a point through a clip. Outfits share her own points, a skin has its own.
static func points(base: String, kind: String, set_name: String = "") -> Array:
	return clip_of(base, set_name)[kind]

## Raw numbers of a point ("grip", "hands", "head", "back") in the cell now shown.
static func values(sprite: AnimatedSprite2D, kind: String) -> Array:
	var base := base_of(sprite.animation)
	if not Sheets.CLIPS.has(base):
		base = "hook_idle"
	var numbers := points(base, kind, figure_of(sprite))
	var width := int(numbers.size() / float(Sheets.CLIPS[base].count)) # or: @warning_ignore("integer_division")
	return numbers.slice(sprite.frame * width, (sprite.frame + 1) * width)

## Where a point sits in the space of the sprite's parent, following tilt, squash and facing.
static func point(sprite: AnimatedSprite2D, kind: String) -> Vector2:
	var v := values(sprite, kind)
	return sprite.transform * (Vector2(-v[0] if sprite.flip_h else v[0], v[1]) / ART_SCALE)

## A point in world pixels from her feet, by clip time, blended between cells.
static func offset_at(base: String, kind: String, seconds: float, direction: int, set_name: String = "") -> Vector2:
	var clip := clip_of(base, set_name)
	var numbers: Array = clip[kind]
	var width := int(numbers.size() / float(clip.count))
	var i := frame_at(base, seconds, set_name)
	var next: int = (i + 1) % int(clip.count) if clip.loop else mini(i + 1, int(clip.count) - 1)
	var at := fposmod(seconds, clip.length) if clip.loop else seconds
	var end: float = clip.time[i + 1] if i + 1 < clip.count else clip.length
	var part := clampf((at - clip.time[i]) / maxf(0.001, end - clip.time[i]), 0.0, 1.0)
	var here := Vector2(numbers[i * width], numbers[i * width + 1]).lerp(Vector2(numbers[next * width], numbers[next * width + 1]), part)
	return Vector2(-here.x if direction < 0 else here.x, here.y)
