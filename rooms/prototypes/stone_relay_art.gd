@tool
extends Node2D
## Original painting is optional until the owner uploads the binary asset.
const PAINTING_PATH := "res://art/sunken_ziggurat/stone_relay_sanctuary.webp"
const PAINTING_SIZE := Vector2(1600,820)
const TREAD_Y := 620.0
@export var painting_override: Texture2D

func _ready() -> void:
	var art := painting_override
	if art == null and ResourceLoader.exists(PAINTING_PATH,"Texture2D"):
		art = load(PAINTING_PATH) as Texture2D
	var painting := $SanctuaryPainting as TextureRect
	# Refuse incorrectly sized assets instead of silently shifting the floor.
	var valid := art != null and art.get_size() == PAINTING_SIZE
	painting.texture = art if valid else null
	painting.visible = valid
	for child in get_children():
		if child != painting and child is TextureRect:
			child.visible = not valid
