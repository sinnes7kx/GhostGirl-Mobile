class_name PuzzleCircuit
extends Node2D
## Visible wiring. Reads any mechanism, combines the readings, drives any other
## mechanism, and glows along `path` so cause and effect can be read on screen.
signal changed(on: bool)
enum Mode { ALL, ANY }
const GLOW := preload("res://art/effects/moon_glow.tres")
@export var inputs: Array[NodePath] = []
@export var outputs: Array[NodePath] = []
@export var mode := Mode.ALL
## Output is the opposite of the combined inputs.
@export var invert := false
## Remember the first success for the rest of the attempt.
@export var latched := false
## Conduit in room coordinates. Leave empty for hidden wiring.
@export var path := PackedVector2Array()
@export var live_color := Color("ffcf8a")
var on := false
var _known := false
var _light := 0.0
var _clock := 0.0

static func reads_on(node: Node) -> bool:
	if node == null:
		return false
	if node.has_method("is_powered"):
		return bool(node.call("is_powered"))
	if node is PressurePlate:
		return (node as PressurePlate).pressed
	if node is Gate:
		return (node as Gate).is_open
	return false

static func drive(node: Node, value: bool) -> void:
	if node is Gate:
		(node as Gate).set_open(value)
	elif node is MoonLift:
		(node as MoonLift).powered = value
	elif node != null and node.has_method("set_powered"):
		node.call("set_powered", value)

func is_powered() -> bool:
	return on

func _ready() -> void:
	process_physics_priority = 20
	z_index = -1

func _physics_process(_delta: float) -> void:
	var value := mode == Mode.ALL
	for input in inputs:
		var reading := reads_on(get_node_or_null(input))
		value = (value and reading) if mode == Mode.ALL else (value or reading)
	if invert:
		value = not value
	if latched and on:
		value = true
	if _known and value == on:
		return
	on = value
	_known = true
	for output in outputs:
		drive(get_node_or_null(output), on)
	changed.emit(on)

func _process(delta: float) -> void:
	_clock += delta
	_light = move_toward(_light, 1.0 if on else 0.0, delta * 3.0)
	if path.size() >= 2:
		queue_redraw()

func _draw() -> void:
	if path.size() < 2:
		return
	draw_polyline(path, Color("2a2135"), 8.0, true)
	draw_polyline(path, Color("80708f").lerp(live_color, _light), 2.4, true)
	if _light > 0.0:
		draw_polyline(path, Color(live_color, 0.16 * _light), 15.0, true)
	var total := 0.0
	for i in path.size() - 1:
		total += path[i].distance_to(path[i + 1])
	var spacing := 46.0
	var walk := fposmod(_clock * 34.0 * _light, spacing)
	while walk < total:
		var left := walk
		for i in path.size() - 1:
			var span := path[i].distance_to(path[i + 1])
			if left <= span:
				var p := path[i].lerp(path[i + 1], left / maxf(1.0, span))
				draw_circle(p, 3.2, Color("9a89a8").lerp(live_color.lerp(Color.WHITE, 0.4), _light))
				if _light > 0.0:
					draw_texture_rect(GLOW, Rect2(p - Vector2(12, 12), Vector2(24, 24)), false, Color(live_color, 0.5 * _light))
				break
			left -= span
		walk += spacing
