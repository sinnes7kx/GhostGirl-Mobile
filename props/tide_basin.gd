class_name TideBasin
extends Node2D
## A body of water. Position is the top left of the basin, `size` its extent; `level` is where the
## water stands, in room coordinates. What floats follows it; she cannot swim.
const WATER := preload("res://effects/tide_water.gdshader")
const FLOATS := 0.55               ## how much of a floating thing is under water
@export var size := Vector2(400, 350)
@export var level := 900.0
var pace := 0.0                    ## how fast it is rising (negative) or falling, for sound and foam
var _sheet: ColorRect
var _before := 0.0

func _ready() -> void:
	_before = level
	_sheet = ColorRect.new()
	_sheet.name = "Water"
	_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.size = size
	_sheet.z_index = 3
	var paint := ShaderMaterial.new()
	paint.shader = WATER
	paint.set_shader_parameter("extent", size)
	_sheet.material = paint
	add_child(_sheet)
	_show()

func _show() -> void:
	(_sheet.material as ShaderMaterial).set_shader_parameter("surface", level - global_position.y)
	(_sheet.material as ShaderMaterial).set_shader_parameter("foam", clampf(absf(pace) / 120.0, 0.0, 1.0))

func over(at: Vector2) -> bool:
	return at.x > global_position.x and at.x < global_position.x + size.x and at.y > global_position.y - 60.0 and at.y < global_position.y + size.y + 40.0

func move_toward_level(target: float, step: float) -> void:
	level = move_toward(level, target, step)

func _physics_process(delta: float) -> void:
	pace = lerpf(pace, (level - _before) / maxf(delta, 0.0001), 0.2)
	_before = level

func _process(_delta: float) -> void:
	_show()

## Things of wood bob up and lie still on the surface.
func carry(cargo: Crate, delta: float) -> void:
	if cargo.freeze or cargo._respawning or not over(cargo.global_position):
		return
	var under := clampf((cargo.global_position.y + Crate.SIZE * 0.5 - level) / Crate.SIZE, 0.0, 1.0)
	if under <= 0.0:
		return
	cargo.sleeping = false
	var weight := float(ProjectSettings.get_setting("physics/2d/default_gravity")) * cargo.gravity_scale
	cargo.linear_velocity.y += -weight * under / FLOATS * delta
	cargo.linear_velocity.y = lerpf(cargo.linear_velocity.y, pace, minf(1.0, delta * 5.0 * under))
	cargo.linear_velocity.x = lerpf(cargo.linear_velocity.x, 0.0, minf(1.0, delta * 1.6 * under))
