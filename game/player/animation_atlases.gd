extends RefCounted
## Uniform 2172x724 sheets: 2 px margin, 8 x 271 columns, 2 x 362 rows.
## Direction rows retain the same chronological order.
const CELL := Vector2i(271, 362)
const SHEET := Vector2i(2172, 724)
const OLD_CELL := Vector2i(128, 110)
const BASELINE := 335.0
const ART_SCALE := 0.30
const DIR := "res://art/player/hd/"

static func build(include_hook_art: bool = true) -> SpriteFrames:
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	for anim in ["idle", "walk"]:
		var legacy := load("res://art/player/%s_right.png" % anim) as Texture2D
		frames.add_animation(anim)
		frames.set_animation_speed(anim, 8.0 if anim == "idle" else 12.0)
		if legacy:
			for i in 8:
				_append(frames, anim, legacy, Rect2(i * OLD_CELL.x, 0, OLD_CELL.x, OLD_CELL.y))
	for anim in ["hook_idle", "hook_walk", "spell_cast", "hook_use", "hook_swing", "object_pickup", "object_carry", "object_throw", "hook_jump", "hook_release"]:
		if anim == "hook_use" and not include_hook_art:
			continue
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
			frames.set_animation_loop(name, anim in ["hook_idle", "hook_walk", "object_carry"])
			frames.set_animation_speed(name, 8.0 if anim == "hook_idle" else 12.0)
			for i in 8:
				_append(frames, name, tex, Rect2(2 + i * CELL.x, row * CELL.y, CELL.x, CELL.y))
	_add_hook_fallback(frames)
	return frames

## Use the existing approved HD poses if the optional full action atlas is absent.
static func _add_hook_fallback(frames: SpriteFrames) -> void:
	for suffix in ["_right", "_left"]:
		var name: String = "hook_use" + suffix
		var idle: String = "hook_idle" + suffix
		var cast: String = "spell_cast" + suffix
		if frames.has_animation(name) or not frames.has_animation(idle) or not frames.has_animation(cast):
			continue
		frames.add_animation(name)
		frames.set_animation_loop(name, false)
		frames.set_animation_speed(name, 12.0)
		for index in [0, 1, 2]:
			frames.add_frame(name, frames.get_frame_texture(idle, index))
		for index in [2, 3, 5]:
			frames.add_frame(name, frames.get_frame_texture(cast, index))
		for index in [6, 7]:
			frames.add_frame(name, frames.get_frame_texture(idle, index))

static func _append(frames: SpriteFrames, name: String, tex: Texture2D, region: Rect2) -> void:
	var atlas := AtlasTexture.new()
	atlas.atlas = tex
	atlas.region = region
	atlas.filter_clip = true
	frames.add_frame(name, atlas)

## Keep the approved HD silhouette even if a particular action atlas is absent.
## Return true when the requested action has usable art, including an
## opposite-direction sheet. Idle fallback returns false for action callers.
static func select(sprite: AnimatedSprite2D, base: String, direction: int, speed: float = 1.0, manual: bool = false) -> bool:
	var suffix := "_left" if direction < 0 else "_right"
	var other := "_right" if direction < 0 else "_left"
	var name := base+suffix
	var exact := sprite.sprite_frames.has_animation(name)
	var mirrored := false
	var use_hd := exact
	var action_available := exact
	if not exact and sprite.sprite_frames.has_animation(base+other):
		name = base+other
		use_hd = true
		mirrored = true
		action_available = true
	elif not exact:
		var rest := "hook_walk" if base in ["walk","hook_walk"] else "hook_idle"
		if sprite.sprite_frames.has_animation(rest+suffix):
			name = rest+suffix
			use_hd = true
		elif sprite.sprite_frames.has_animation(rest+other):
			name = rest+other
			use_hd = true
			mirrored = true
		else:
			name = "walk" if rest=="hook_walk" else "idle"
			mirrored = direction<0
	if not sprite.sprite_frames.has_animation(name):
		return false
	sprite.flip_h = mirrored
	sprite.scale = Vector2.ONE*(ART_SCALE if use_hd else 0.92)
	sprite.offset = Vector2(0,CELL.y/2.0-BASELINE if use_hd else -52.0)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	if manual:
		if sprite.animation!=name:
			sprite.animation = name
		sprite.pause()
	elif sprite.animation!=name or not sprite.is_playing():
		sprite.play(name)
	sprite.speed_scale = speed
	return action_available

## A shared distance phase keeps the left/right walk rows in sync. The
## animation advances only when the character actually travels along a floor.
static func gait(sprite: AnimatedSprite2D, base: String, direction: int, phase: float) -> void:
	select(sprite,base,direction,1.0,true)
	var count := sprite.sprite_frames.get_frame_count(sprite.animation)
	if count<=0:
		return
	var position := fposmod(phase,1.0)*float(count)
	sprite.pause()
	sprite.set_frame_and_progress(clampi(int(position),0,count-1),fposmod(position,1.0))
