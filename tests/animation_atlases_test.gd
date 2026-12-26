extends Node
const Atlases = preload("res://player/animation_atlases.gd")
const Accessories = preload("res://effects/cosmetic_accessories.gd")
const Orb = preload("res://player/moon_orb_effect.gd")
var failures := 0

func _ready() -> void:
	_run.call_deferred()

func check(ok: bool, message: String) -> void:
	print(("PASS " if ok else "FAIL ") + message)
	if not ok:
		failures += 1

func _run() -> void:
	var frames: SpriteFrames = load("res://player/ghost_girl_frames.tres")
	var clips: Dictionary = Atlases.Sheets.CLIPS
	check(clips.size() == 16 and frames.get_animation_names().size() == 32, "sixteen clips, each facing both ways")
	var used := {}
	for base: String in clips:
		var clip: Dictionary = clips[base]
		var ok: bool = clip.count > 8
		for suffix in ["_right", "_left"]:
			var name: String = base + suffix
			ok = ok and frames.has_animation(name) and frames.get_frame_count(name) == clip.count and frames.get_animation_loop(name) == clip.loop
			var total := 0.0
			for i: int in frames.get_frame_count(name) if ok else 0:
				var frame := frames.get_frame_texture(name, i) as AtlasTexture
				ok = ok and frame.region == Atlases.region(base, i) and frame.filter_clip and frame.atlas == Atlases.texture(clip.sheet, "body")
				total += frames.get_frame_duration(name, i) / frames.get_animation_speed(name)
			ok = ok and absf(total - clip.length) < 0.12
		check(ok, base + " cells, timing and loop")
		var steps := true
		for i: int in clip.count:
			steps = steps and Atlases.frame_at(base, clip.time[i]) == i
			var cell := "%s %d" % [clip.sheet, int(clip.start) + i]
			steps = steps and not used.has(cell)
			used[cell] = true
		for kind: String in {"hands": 2, "grip": 4, "head": 3, "back": 3}:
			steps = steps and (clip[kind] as Array).size() == int(clip.count) * int({"hands": 2, "grip": 4, "head": 3, "back": 3}[kind])
		check(steps, base + " own cells and attachment points")
		for layer in ["body", "dress", "hair"]:
			var tex := Atlases.texture(clip.sheet, layer)
			if tex == null or tex.get_size() != Atlases.CELL * 8.0:
				check(false, "%s %s layer is an 8 x 8 sheet" % [clip.sheet, layer])
	check(used.size() == 11 * 64 + 54, "twelve sheets, only the fall's a little shorter")
	for base: String in ["hook_walk", "hook_jump", "fall", "hook_swing", "hook_use", "hook_air", "hook_release", "spell_cast", "object_throw", "object_carry"]:
		var times: Array = clips[base].time
		var longest: float = clips[base].length - times[-1]
		for i in range(1, times.size()):
			longest = maxf(longest, times[i] - times[i - 1])
		check(longest < 0.043, "%s never holds a picture for long (%.3f s)" % [base, longest])
	var sprite := AnimatedSprite2D.new()
	sprite.sprite_frames = frames
	add_child(sprite)
	for side in [1, -1]:
		check(Atlases.select(sprite, "hook_idle", side) and sprite.flip_h == (side < 0), "facing %d" % side)
		var corner := sprite.offset - Atlases.CELL * 0.5
		var feet := Vector2(Atlases.CELL.x - Atlases.ORIGIN.x if side < 0 else Atlases.ORIGIN.x, Atlases.ORIGIN.y)
		check((corner + feet).is_zero_approx(), "feet stand on the origin")
		var head := Atlases.point(sprite, "head")
		check(head.y < -85.0 and head.y > -110.0 and absf(head.x) < 20.0, "crown of her head is where a halo belongs")
	var dress := (sprite.material as ShaderMaterial).get_shader_parameter("dress") as Texture2D
	check(dress == Atlases.texture("idle", "dress"), "dress layer follows the sheet")
	Atlases.tint_dress(sprite, Color.CORAL)
	check(Atlases.select(sprite, "spell_cast", 1) and sprite.animation == "spell_cast_right", "cast selected")
	check((sprite.material as ShaderMaterial).get_shader_parameter("dress") == Atlases.texture("magic", "dress") and Atlases.dress_tint(sprite) == Color.CORAL and sprite.modulate == Color.WHITE, "a new sheet keeps the dress colour and leaves her skin alone")
	await get_tree().create_timer(Atlases.length("spell_cast") + 0.2).timeout
	check(not sprite.is_playing() and sprite.frame == int(clips.spell_cast.count) - 1, "cast completes once on last frame")
	check(not Atlases.select(sprite, "no_such_clip", 1) and sprite.animation == "hook_idle_right", "unknown action falls back to idle")
	for entry: Dictionary in Cosmetics.CATALOG:
		if not (entry.has("outfit") or entry.has("hair") or entry.has("shoes")):
			continue
		var set_name: String = entry.outfit if entry.has("outfit") else ("hair/" + String(entry.hair) if entry.has("hair") else "shoes/" + String(entry.shoes))
		check(Atlases.has_set(set_name), String(entry.id) + " has all its sheets")
		var clothes: Dictionary = Cosmetics.clothes_for({entry.slot: {"id": entry.id, "tint": 0}})
		Atlases.prepare(clothes)
		Atlases.wear(sprite, clothes)
		Atlases.select(sprite, "hook_walk", 1)
		var layer := "dress" if entry.has("outfit") else "shoes" if entry.has("shoes") else ("tie" if entry.hair == "pigtails" else "hair")
		var shown := (sprite.material as ShaderMaterial).get_shader_parameter(layer) as Texture2D
		check(shown != null and shown == Atlases.texture("walk", layer, set_name) and shown.get_size() == Atlases.CELL * 8.0, String(entry.id) + " is worn in motion")
		check(Atlases.clothes_of(sprite) == clothes, "an echo can copy " + String(entry.id))
	var stage := Node2D.new()
	add_child(stage)
	var worn := AnimatedSprite2D.new()
	worn.sprite_frames = frames
	stage.add_child(worn)
	var accessories := Accessories.new()
	stage.add_child(accessories)
	accessories.bind_sprite(worn)
	for id: String in Accessories.MODELLED:
		var known := false
		for entry: Dictionary in Cosmetics.CATALOG:
			known = known or (entry.id == id and entry.slot == "headpiece")
		accessories.set_look({"id": id, "tint": 0}, {})
		var piece := accessories.get_node_or_null("Headpiece") as Sprite2D
		check(known and piece != null and piece.visible and piece.texture == Cosmetics.wearable_texture(id) and piece.texture != null, id + " is worn on her head")
		Atlases.select(worn, "hook_walk", 1)
		accessories._place_head()
		var right := piece.transform.x.x
		var at := stage.get_global_transform() * Atlases.point(worn, "head")
		var follows := piece.global_position.distance_to(at) < 0.5
		Atlases.select(worn, "hook_walk", -1)
		accessories._place_head()
		check(follows and right * piece.transform.x.x < 0.0, id + " follows her head and turns with her")
	accessories.set_look({}, {})
	check(not (accessories.get_node("Headpiece") as Sprite2D).visible, "a bare head stays bare")
	stage.queue_free()
	Atlases.wear(sprite, {})
	var barefoot := Atlases.point(sprite, "grip")
	Atlases.wear(sprite, {"shoes": "shoes/glass"})
	check(is_equal_approx(barefoot.y - Atlases.point(sprite, "grip").y, Atlases.HEEL * Atlases.ART_SCALE), "her hands rise with the heel")
	Atlases.wear(sprite, {})
	check((sprite.material as ShaderMaterial).get_shader_parameter("shoes") == null and Atlases.heel_of(sprite) == 0.0, "barefoot again")
	Atlases.prepare({})
	check((sprite.material as ShaderMaterial).get_shader_parameter("hair") == Atlases.texture("walk", "hair"), "her own long hair is back")
	check((sprite.material as ShaderMaterial).get_shader_parameter("dress") == Atlases.texture("walk", "dress") and (sprite.material as ShaderMaterial).get_shader_parameter("tie") == null, "her own white dress is underneath")
	var orb := Orb.new()
	add_child(orb)
	await get_tree().create_timer(0.25).timeout
	check(is_instance_valid(orb) and orb.position.x>0.0, "separate orb travels before expiry")
	await get_tree().create_timer(1.75).timeout
	check(not is_instance_valid(orb), "separate orb expires after flight and impact")
	print("RESULT %d failures" % failures)
	await preload("res://tests/test_shutdown.gd").finish(self,failures)
