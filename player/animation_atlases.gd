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
## Shoes with heels are drawn this much below her bare feet, so she stands that much higher in them.
const HEEL := 5.0
const STOCKINGS := ["violet_stripes", "prism_stripes"]      ## worn without shoes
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

## `set_name` is "" for her white dress, an outfit ("patchwork"), a skin ("two_legs"), a hairstyle ("hair/pigtails")
## or shoes ("shoes/ivory"). What was made for a skin lies in that skin's folder: "two_legs/hair/lilac_reverie".
static func texture(sheet: String, layer: String, set_name: String = "") -> Texture2D:
	var path := DIR + (set_name + "/" if set_name != "" else "") + sheet + "_" + layer + ".png"
	if not _textures.has(path):
		_textures[path] = load(path) if ResourceLoader.exists(path) else null
	return _textures[path] as Texture2D

## Whether every sheet of a skin, outfit, hairstyle or pair of shoes is installed.
static func has_set(set_name: String) -> bool:
	# Asked for every frame by whoever draws her, so the files are only looked for once.
	if not _complete.has(set_name):
		_complete[set_name] = _find_set(set_name)
	return _complete[set_name]

static func _find_set(set_name: String) -> bool:
	# A skin is a whole figure. An outfit needs its dress; body and hair only where they differ from her own.
	var layers := ["dress"]
	var needed := 1
	if SKINS.has(set_name):
		layers = ["body", "dress", "hair"]
		needed = 3
	elif "hair/" in set_name:
		layers = ["hair", "tie"]
	elif "shoes/" in set_name:
		layers = ["body"]
	for base: String in Sheets.CLIPS:
		var there := 0
		for layer: String in layers:
			there += int(ResourceLoader.exists(DIR + set_name + "/" + String(Sheets.CLIPS[base].sheet) + "_" + layer + ".png"))
		if there < needed:
			return false
	return true

## A layer of what she wears: the outfit's own, else that of the figure below it.
static func layer(sheet: String, kind: String, clothes: Dictionary) -> Texture2D:
	var outfit := String(clothes.get("outfit", ""))
	var own := texture(sheet, kind, outfit) if outfit != "" else null
	if own != null:
		return own
	return texture(sheet, kind, String(clothes.get("skin", "")))

## Her hair on one sheet: a hairstyle with a `hair` layer of its own takes the place of her long hair,
## one with only a `tie` layer is tied into it.
static func locks(sheet: String, clothes: Dictionary) -> Texture2D:
	var hair := String(clothes.get("hair", ""))
	var own := texture(sheet, "hair", hair) if hair != "" else null
	return own if own != null else layer(sheet, "hair", clothes)

## Who she is: her skin, else her outfit, else "". Says which points and seconds are hers.
static func figure(clothes: Dictionary) -> String:
	var skin := String(clothes.get("skin", ""))
	return skin if skin != "" else String(clothes.get("outfit", ""))

static func figure_of(item: CanvasItem) -> String:
	return figure({"outfit": item.get_meta("girl_outfit", ""), "skin": item.get_meta("girl_skin", "")})

## What of her lies over the thing she holds.
static func front_of(item: CanvasItem, sheet: String) -> Texture2D:
	return layer(sheet, "front", {"outfit": item.get_meta("girl_outfit", ""), "skin": item.get_meta("girl_skin", "")})

## One clip as that figure plays it. Cells are the same for every figure; points and seconds may not be.
static func clip_of(base: String, set_name: String = "") -> Dictionary:
	return (SKINS.get(set_name, Sheets.CLIPS) as Dictionary)[base]

## Load everything she wears before she moves and let go of what she took off.
static func prepare(clothes: Dictionary) -> void:
	var hair := String(clothes.get("hair", ""))
	var shoes := String(clothes.get("shoes", ""))
	var worn := [String(clothes.get("skin", "")), String(clothes.get("outfit", "")), hair, shoes]
	for path: String in _textures.keys():
		var set_name := path.trim_prefix(DIR).get_base_dir()
		if set_name != "" and set_name not in worn:
			_textures.erase(path)
	for base: String in Sheets.CLIPS:
		var sheet: String = Sheets.CLIPS[base].sheet
		for kind: String in ["body", "dress", "front"]:
			layer(sheet, kind, clothes)
		locks(sheet, clothes)
		if hair != "":
			texture(sheet, "tie", hair)
		if shoes != "":
			texture(sheet, "body", shoes)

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

static func offset(direction: int, shoes: String = "") -> Vector2:
	var at := CELL * 0.5 - ORIGIN - Vector2(0, lift(shoes))
	return Vector2(-at.x, at.y) if direction < 0 else at

## How much higher she stands in these shoes, in cell pixels.
static func lift(shoes: String) -> float:
	return 0.0 if shoes == "" or shoes.get_file() in STOCKINGS else HEEL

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
	sprite.offset = offset(direction, sprite.get_meta("girl_shoes", ""))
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

## How far down a cell her legs begin, where stockings are laid over them. A skin in a shorter dress shows more.
static func knee_of(clothes: Dictionary) -> float:
	return 0.56 if String(clothes.get("skin", "")) != "" else 0.62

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
	var clothes := {"outfit": item.get_meta("girl_outfit", ""), "hair": item.get_meta("girl_hair", ""), "skin": item.get_meta("girl_skin", "")}
	var hair: String = clothes.hair
	var body := layer(sheet, "body", clothes)
	var other := body != texture(sheet, "body")
	own.set_shader_parameter("dress", layer(sheet, "dress", clothes))
	own.set_shader_parameter("hair", locks(sheet, clothes))
	own.set_shader_parameter("use_other_body", other)
	own.set_shader_parameter("other_body", body if other else null)
	own.set_shader_parameter("knee", knee_of(clothes))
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
		var girl := item as AnimatedSprite2D
		girl.speed_scale = pace(girl)
		girl.offset = offset(-1 if girl.flip_h else 1, shoes)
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
	return sprite.transform * (Vector2(-v[0] if sprite.flip_h else v[0], v[1]) / ART_SCALE - Vector2(0, lift(sprite.get_meta("girl_shoes", ""))))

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
