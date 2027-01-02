extends RefCounted
## What a rarity looks like: its light, the painted pieces that fly with it and the shine on the item
## itself. The five steps are Faded, Lace, Rose, Moonlit, Eternal, as in Cosmetics.TIER_NAMES.
const LIGHT := preload("res://effects/rarity_light.gdshader")
const SHINE := preload("res://effects/rarity_shine.gdshader")
const CONFETTI := preload("res://effects/confetti.gdshader")
const VEIL := preload("res://art/effects/veil_noise.png")   ## soft seamless cloud, made for the light
const STAR_STRIP := preload("res://art/effects/confetti_prism_stardust.png")
## Strips of six paintings side by side: four pieces, a spark and a soft glow. They are the trails from
## art/parlour/world, imported here with mipmaps because they are drawn very small.
const STRIPS := [STAR_STRIP, STAR_STRIP, preload("res://art/effects/confetti_crimson_petals.png"), preload("res://art/effects/confetti_violet_petals.png"), preload("res://art/effects/confetti_golden_hours.png")]
const CELLS := 6
const FIRST_CELL := [5, 4, 0, 0, 0]          ## the plain ones only give glows and sparks
const DEEP := [Color("6d6578"), Color("c9b6a2"), Color("8f1f4c"), Color("5d4bd0"), Color("c4203f")]
## How much of the grand moment a find gets: the dark breath, the slam, the double wave, the emblem.
const GRAND := [0.0, 0.0, 0.15, 0.5, 1.0]
## Painting, where its middle is and how tall it stands, in screen heights.
const EMBLEMS := {
	3: ["res://art/parlour/world/halo_crescent_stars.png", Vector2(0.35, 0.622), 1.45],
	4: ["res://art/parlour/world/glow_orrery.png", Vector2(0.5, 0.5), 0.95],
}
const SHINE_FROM := 2                        ## Rose is the first whose picture shines

## Light that streams from a middle. `upward` is 1 for a chest's mouth and 0 for all around.
static func light(tier: int, tint: Color, upward: float) -> ShaderMaterial:
	var own := ShaderMaterial.new()
	own.shader = LIGHT
	own.set_shader_parameter("veil", VEIL)
	own.set_shader_parameter("tint", tint)
	own.set_shader_parameter("deep", DEEP[tier])
	own.set_shader_parameter("level", float(tier) / 4.0)
	own.set_shader_parameter("upward", upward)
	return own

## The shine on a picture, which keeps the light the item has of its own (Cosmetics.shine). Nothing below Rose.
static func shine(tier: int, tint: Color, living: Dictionary = {}) -> ShaderMaterial:
	if tier < SHINE_FROM:
		return null
	var own := ShaderMaterial.new()
	own.shader = SHINE
	own.set_shader_parameter("tint", tint)
	own.set_shader_parameter("level", float(tier - SHINE_FROM) * 0.5)
	for key: String in living:
		own.set_shader_parameter(key, living[key])
	return own

## Painted confetti over a whole screen, in one draw call. `near` is the depth it has, 0 far to 1 close.
static func confetti(tier: int, amount: int, sparks: bool, near: Vector2) -> MultiMeshInstance2D:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_2D
	many.use_custom_data = true
	many.mesh = quad
	many.instance_count = amount
	for i in amount:
		many.set_instance_transform_2d(i, Transform2D.IDENTITY)
		many.set_instance_custom_data(i, Color(randf(), randf(), randf(), randf()))
	var own := ShaderMaterial.new()
	own.shader = CONFETTI
	own.set_shader_parameter("near_from", near.x)
	own.set_shader_parameter("near_to", near.y)
	own.set_shader_parameter("first", float(4 if sparks else FIRST_CELL[tier]))
	own.set_shader_parameter("force", 0.55 + 0.15 * tier)
	own.set_shader_parameter("large", 0.75 + 0.07 * tier)
	var out := MultiMeshInstance2D.new()
	out.multimesh = many
	out.texture = STAR_STRIP if sparks else STRIPS[tier]
	out.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	out.material = own
	return out

## One burst of the rarity's painted pieces.
static func pieces(tier: int, amount: int, sparks: bool) -> CPUParticles2D:
	var out := CPUParticles2D.new()
	var sheet := CanvasItemMaterial.new()
	sheet.particles_animation = true
	sheet.particles_anim_h_frames = CELLS
	sheet.particles_anim_v_frames = 1
	out.material = sheet
	out.texture = STAR_STRIP if sparks else STRIPS[tier]
	out.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	# A little inside the range, so that rounding never shows the next cell.
	out.anim_offset_min = (float(4 if sparks else FIRST_CELL[tier]) + 0.05) / CELLS
	out.anim_offset_max = 0.99
	out.emitting = false
	out.one_shot = true
	out.explosiveness = 0.94
	out.amount = amount
	out.direction = Vector2.UP
	out.angle_max = 360.0
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.08, 0.6, 1.0])
	fade.colors = PackedColorArray([Color(1, 1, 1, 0), Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)])
	out.color_ramp = fade
	return out
