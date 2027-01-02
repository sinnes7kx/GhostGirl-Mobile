extends Node2D
## Where an Eternal hook bites. Each has a strike of its own, drawn by one shader on one square: the keeper's
## dial of ticks, the collapse of dark matter, the reaper's two cuts and the souls that rise from them, and
## the rose that opens and lets its petals go.
const SQUARE := preload("res://art/effects/moon_glow.tres")
const SHADERS := {
	"dial": preload("res://effects/strike_dial.gdshader"),
	"collapse": preload("res://effects/strike_collapse.gdshader"),
	"souls": preload("res://effects/strike_souls.gdshader"),
	"bloom": preload("res://effects/strike_bloom.gdshader"),
}
const DURATION := 0.8
var style := "dial"
var age := 0.0
var reach := 105.0   ## from the middle to the edge of the square

static func strike(host: Node, at: Vector2, along: Vector2, look: Dictionary, tint: Color, strength: float = 1.0) -> Node2D:
	var hit := (load("res://effects/eternal_strike.gd") as GDScript).new() as Node2D
	hit.style = str(look.style)
	hit.reach *= lerpf(0.55, 1.0, clampf(strength, 0.0, 1.0))
	hit.name = "EternalStrike"
	hit.top_level = true
	hit.z_index = 6
	hit.position = at
	hit.self_modulate = tint
	var own := ShaderMaterial.new()
	own.shader = SHADERS[hit.style]
	own.set_shader_parameter("light", Color(str(look.light)))
	own.set_shader_parameter("polish", Color(str(look.polish)))
	own.set_shader_parameter("turn", along.angle() if not along.is_zero_approx() else 0.0)
	hit.material = own
	host.add_child(hit)
	return hit

func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF

func _process(delta: float) -> void:
	age += delta
	if age >= DURATION:
		queue_free()
	else:
		(material as ShaderMaterial).set_shader_parameter("age", age / DURATION)

func _draw() -> void:
	draw_texture_rect(SQUARE, Rect2(-reach, -reach, reach * 2.0, reach * 2.0), false)
