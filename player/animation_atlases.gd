extends RefCounted
## Ghost Girl's 8 x 8 sprite sheets. Every sheet exists once per layer (body, dress,
## hair) with identical cells; the body layer is the sprite's texture and a small
## shader lays the other two over it, so a dress or hairstyle can be swapped alone.
## All cells face right; facing left mirrors the picture around her feet.
const Sheets = preload("res://player/ghost_girl_sheets.gd")
const LAYERS := preload("res://player/ghost_girl_layers.gdshader")
const DIR := "res://art/player/girl/"
const CELL := Sheets.CELL
const COLUMNS := 8
const ORIGIN := Sheets.ORIGIN      ## her feet inside a cell
const ART_SCALE := Sheets.SCALE
const HEEL := 5.0                  ## sheet pixels the small heel of her shoes lifts her
static var _textures: Dictionary = {}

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

## `set_name` is "" for her white dress, an outfit ("patchwork"), a hairstyle ("hair/pigtails") or shoes ("shoes/glass").
static func texture(sheet: String, layer: String, set_name: String = "") -> Texture2D:
	var path := DIR + (set_name + "/" if set_name != "" else "") + sheet + "_" + layer + ".png"
	if not _textures.has(path):
		_textures[path] = load(path) if ResourceLoader.exists(path) else null
	return _textures[path] as Texture2D

## Whether every sheet of an outfit or hairstyle is installed.
static func has_set(set_name: String) -> bool:
	if set_name.begins_with("shoes/"):
		for base: String in Sheets.CLIPS:
			var sheet: String = Sheets.CLIPS[base].sheet
			if not (ResourceLoader.exists(DIR + set_name + "/" + sheet + "_shoes.png") and ResourceLoader.exists(DIR + "shoes/" + sheet + "_legs.png")):
				return false
		return true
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

## Load everything she wears before she moves and let go of what she took off.
static func prepare(clothes: Dictionary) -> void:
	var worn := [String(clothes.get("outfit", "")), String(clothes.get("hair", "")), String(clothes.get("shoes", ""))]
	for path: String in _textures.keys():
		var set_name := path.trim_prefix(DIR).get_base_dir()
		if set_name != "" and set_name not in worn and (set_name != "shoes" or worn[2] == ""):
			_textures.erase(path)
	for base: String in Sheets.CLIPS:
		var sheet: String = Sheets.CLIPS[base].sheet
		for layer in ["body", "dress", "front"]:
			texture(sheet, layer, worn[0])
		locks(sheet, worn[0], worn[1])
		if worn[1] != "":
			texture(sheet, "tie", worn[1])
		if worn[2] != "":
			texture(sheet, "shoes", worn[2])
			texture(sheet, "legs", "shoes")

static func region(base: String, frame: int) -> Rect2:
	var cell: int = int(Sheets.CLIPS[base].start) + frame
	return Rect2(Vector2(cell % COLUMNS, cell / COLUMNS) * CELL, CELL)

static func base_of(animation: String) -> String:
	return animation.trim_suffix("_right").trim_suffix("_left")

static func length(base: String) -> float:
	return Sheets.CLIPS[base].length

## The cell shown `seconds` into a clip. Cells are closer together where she moves fast.
static func frame_at(base: String, seconds: float) -> int:
	var clip: Dictionary = Sheets.CLIPS[base]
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
	sprite.speed_scale = speed
	dress(sprite, base)
	return found

## Show one moment of a clip; whoever calls owns the clock.
static func pose(sprite: AnimatedSprite2D, base: String, direction: int, seconds: float) -> void:
	select(sprite, base, direction, 1.0, true)
	sprite.set_frame_and_progress(frame_at(base, seconds), 0.0)

## A distance-driven cycle: she advances only as far as she really travels.
static func gait(sprite: AnimatedSprite2D, base: String, direction: int, phase: float) -> void:
	pose(sprite, base, direction, fposmod(phase, 1.0) * length(base))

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
	var outfit: String = item.get_meta("girl_outfit", "")
	var hair: String = item.get_meta("girl_hair", "")
	var shoes: String = item.get_meta("girl_shoes", "")
	own.set_shader_parameter("dress", texture(sheet, "dress", outfit))
	own.set_shader_parameter("hair", locks(sheet, outfit, hair))
	own.set_shader_parameter("use_other_body", outfit != "")
	own.set_shader_parameter("other_body", texture(sheet, "body", outfit) if outfit != "" else null)
	own.set_shader_parameter("tie", texture(sheet, "tie", hair) if hair != "" else null)
	own.set_shader_parameter("shoes", texture(sheet, "shoes", shoes) if shoes != "" else null)
	own.set_shader_parameter("legs", texture(sheet, "legs", "shoes") if shoes != "" else null)
	own.set_shader_parameter("lift", heel_of(item))

## How far the art stands above its usual place, in sheet pixels: the heel, if she wears shoes.
static func heel_of(item: CanvasItem) -> float:
	return HEEL if item.get_meta("girl_shoes", "") != "" else 0.0

## Put on what Cosmetics.clothes() describes: outfit, hair and the dress colour.
static func wear(item: CanvasItem, clothes: Dictionary) -> void:
	tint_dress(item, clothes.get("color", Color.WHITE))
	var outfit := String(clothes.get("outfit", ""))
	var hair := String(clothes.get("hair", ""))
	var shoes := String(clothes.get("shoes", ""))
	if item.get_meta("girl_outfit", "") == outfit and item.get_meta("girl_hair", "") == hair and item.get_meta("girl_shoes", "") == shoes:
		return
	item.set_meta("girl_outfit", outfit)
	item.set_meta("girl_hair", hair)
	item.set_meta("girl_shoes", shoes)
	var sheet: String = item.get_meta("girl_layers")
	item.set_meta("girl_layers", "")
	for base: String in Sheets.CLIPS:
		if Sheets.CLIPS[base].sheet == sheet:
			dress(item, base)
			break

static func clothes_of(item: CanvasItem) -> Dictionary:
	return {"outfit": item.get_meta("girl_outfit", ""), "hair": item.get_meta("girl_hair", ""), "shoes": item.get_meta("girl_shoes", ""), "color": dress_tint(item)}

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

## Raw numbers of a point ("grip", "hands", "head", "back") in the cell now shown.
static func values(sprite: AnimatedSprite2D, kind: String) -> Array:
	var clip: Dictionary = Sheets.CLIPS.get(base_of(sprite.animation), Sheets.CLIPS["hook_idle"])
	var numbers: Array = clip[kind]
	var width := numbers.size() / int(clip.count)
	return numbers.slice(sprite.frame * width, (sprite.frame + 1) * width)

## Where a point sits in the space of the sprite's parent, following tilt, squash and facing.
static func point(sprite: AnimatedSprite2D, kind: String) -> Vector2:
	var v := values(sprite, kind)
	return sprite.transform * (Vector2(-v[0] if sprite.flip_h else v[0], v[1]) / ART_SCALE - Vector2(0, heel_of(sprite)))

## A point in world pixels from her feet, by clip time, blended between cells.
static func offset_at(base: String, kind: String, seconds: float, direction: int) -> Vector2:
	var clip: Dictionary = Sheets.CLIPS[base]
	var numbers: Array = clip[kind]
	var width := numbers.size() / int(clip.count)
	var i := frame_at(base, seconds)
	var next: int = (i + 1) % int(clip.count) if clip.loop else mini(i + 1, int(clip.count) - 1)
	var at := fposmod(seconds, clip.length) if clip.loop else seconds
	var end: float = clip.time[i + 1] if i + 1 < clip.count else clip.length
	var part := clampf((at - clip.time[i]) / maxf(0.001, end - clip.time[i]), 0.0, 1.0)
	var here := Vector2(numbers[i * width], numbers[i * width + 1]).lerp(Vector2(numbers[next * width], numbers[next * width + 1]), part)
	return Vector2(-here.x if direction < 0 else here.x, here.y)
