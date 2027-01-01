extends RefCounted
## How a launch panel moves and glows. Only pictures: the shove itself is given
## by the machine that owns this, in the same physics tick as before.
## At rest it breathes; with something on it the plate is pressed down and the
## lamps gather; it throws in three frames, rattles, and sinks back on its rams.
const PAINT := preload("res://art/launcher_paint.gd")
const THROW := 0.05
const HOLD := 0.26
const RETURN := 0.72
const REST := Color("b48cf0")
const ARMED := Color("ffcf94")
const FLASH := Color("fff4ea")
var swing := 0.0
var armed := 0.0
var flash := 0.0
var _age := 100.0
var _from := 0.0
var _clock := 0.0

func fire() -> void:
	_from = swing
	_age = 0.0
	flash = 1.0

func update(delta: float, loaded: bool) -> void:
	_clock += delta
	_age += delta
	flash = move_toward(flash, 0.0, delta * 2.2)
	armed = move_toward(armed, 1.0 if loaded else 0.0, delta * (6.0 if loaded else 3.0))
	if _age < THROW:
		swing = lerpf(_from, 1.0, 1.0 - pow(1.0 - _age / THROW, 2.0))
	elif _age < HOLD:
		var t := _age - THROW
		swing = 1.0 - 0.20 * exp(-13.0 * t) * absf(sin(34.0 * t))
	elif _age < HOLD + RETURN:
		var u := (_age - HOLD) / RETURN
		swing = 1.0 - u * u * (3.0 - 2.0 * u)
	else:
		swing = 0.0

func pose() -> int:
	if swing > 0.02:
		return 1 + clampi(roundi(swing * 12.0), 0, 12)
	return 0 if armed > 0.45 else 1

func lamp(powered: bool) -> Color:
	if not powered and flash <= 0.0:
		return Color(0.42, 0.36, 0.52, 0.16)
	var breath := 0.62 + 0.10 * sin(_clock * 2.1)
	var gather := 0.90 + 0.10 * sin(_clock * 13.0)
	return Color(REST, breath).lerp(Color(ARMED, gather), armed).lerp(Color(FLASH, 1.0), flash)

## Light the lamps throw on the floor around them.
func wash(item: CanvasItem, at: Vector2, width: float, powered: bool) -> void:
	var ink := lamp(powered)
	var reach := Vector2(width * 1.5, 64.0 + 70.0 * flash)
	item.draw_texture_rect(PAINT.GLOW, Rect2(at - reach * 0.5, reach), false, Color(ink, ink.a * (0.16 + 0.16 * armed + 0.45 * flash)))
