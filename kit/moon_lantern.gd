class_name MoonLantern
extends Node2D
## A dark lantern her spell lights. Give it an emblem and name it in a Lantern
## Order, which decides whether its turn has come. Position is its middle.
signal struck
const PAINT := preload("res://kit/moon_paint.gd")
@export_range(40.0, 1200.0, 4.0) var chain_length := 200.0
@export var emblem: Texture2D
var lit := false
var settled := false        ## its order is complete; it burns for good
var _light := 0.0
var _clock := 0.0

func _ready() -> void:
	add_to_group("moon_orb_target")
	PAINT.soften(self)
	_clock = position.x * 0.013

func is_powered() -> bool:
	return lit

func can_receive_moonlight() -> bool:
	return not lit and not settled

func receive_moonlight() -> bool:
	if not can_receive_moonlight():
		return false
	lit = true
	struck.emit()
	return true

func put_out() -> void:
	lit = false

func _process(delta: float) -> void:
	_clock += delta
	_light = move_toward(_light, 1.0 if lit else 0.0, delta * (4.0 if lit else 1.8))
	queue_redraw()

func _draw() -> void:
	PAINT.lantern(self, chain_length, emblem, _light, sin(_clock * 7.3) * 0.6 + sin(_clock * 13.1) * 0.4)
