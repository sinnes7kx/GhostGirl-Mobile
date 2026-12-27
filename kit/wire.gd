class_name KitWire
extends PuzzleCircuit
## A wire that finds its own way from every input to every output and lights up
## when it carries power. Made by Connect in the Ghost Girl dock.
const ROUTE := preload("res://kit/kit_route.gd")
## How far above the higher end the wire runs, in tiles.
@export_range(0.0, 10.0, 0.5) var lane_tiles := 1.0
var routes: Array[PackedVector2Array] = []

func _ready() -> void:
	super()
	routes = ROUTE.all(self, inputs, outputs, lane_tiles * 64.0)
	if not routes.is_empty():
		path = routes[0]

func _draw() -> void:
	for line in routes:
		path = line
		super()
