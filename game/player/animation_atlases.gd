extends RefCounted
## Uniform 2172x724 sheets: 2 px margin, 8 x 271 columns, 2 x 362 rows.
## Direction rows retain the same chronological order.
const CELL := Vector2i(271, 362)
const SHEET := Vector2i(2172, 724)
const OLD_CELL := Vector2i(128, 110)
const BASELINE := 335.0
const ART_SCALE := 0.30
const DIR := "res://art/player/hd/"

static func build() -> SpriteFrames:
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	for anim in ["idle", "walk"]:
		var legacy := load("res://art/player/%s_right.png" % anim) as Texture2D
		frames.add_animation(anim)
		frames.set_animation_speed(anim, 8.0 if anim == "idle" else 12.0)
		if legacy:
			for i in 8:
				_append(frames, anim, legacy, Rect2(i * OLD_CELL.x, 0, OLD_CELL.x, OLD_CELL.y))
	for anim in ["hook_idle", "hook_walk", "spell_cast"]:
		var path: String = DIR + anim + ".png"
		if not ResourceLoader.exists(path):
			continue
		var tex := load(path) as Texture2D
		if tex == null or Vector2i(tex.get_size()) != SHEET:
			push_warning("Unexpected animation atlas size: " + path)
			continue
		for row in 2:
			var name: String = anim + ("_right" if row == 0 else "_left")
			frames.add_animation(name)
			frames.set_animation_loop(name, anim != "spell_cast")
			frames.set_animation_speed(name, 8.0 if anim == "hook_idle" else 12.0)
			for i in 8:
				_append(frames, name, tex, Rect2(2 + i * CELL.x, row * CELL.y, CELL.x, CELL.y))
	return frames

static func _append(frames: SpriteFrames, name: String, tex: Texture2D, region: Rect2) -> void:
	var atlas := AtlasTexture.new()
	atlas.atlas = tex
	atlas.region = region
	atlas.filter_clip = true
	frames.add_frame(name, atlas)

static func select(sprite: AnimatedSprite2D, base: String, direction: int, speed: float = 1.0) -> bool:
	var name := base + ("_left" if direction < 0 else "_right")
	var use_hd := sprite.sprite_frames.has_animation(name)
	if not use_hd:
		name = "walk" if base == "hook_walk" or base == "walk" else "idle"
		if not sprite.sprite_frames.has_animation(name):
			return false
	sprite.flip_h = direction < 0 and not use_hd
	sprite.scale = Vector2.ONE * (ART_SCALE if use_hd else 0.92)
	sprite.offset = Vector2(0, CELL.y / 2.0 - BASELINE if use_hd else -52.0)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	if sprite.animation != name:
		sprite.play(name)
	sprite.speed_scale = speed
	return use_hd
