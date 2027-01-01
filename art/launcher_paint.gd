@tool
extends RefCounted
## Pictures of the launch panels, made by tools/level_art/launcher.py. The
## node origin is the middle of the panel, on the floor line.
const PLATE := preload("res://art/launcher/plate.png")
const PLATE_GLOW := preload("res://art/launcher/plate_glow.png")
const PAD := preload("res://art/launcher/pad.png")
const PAD_GLOW := preload("res://art/launcher/pad_glow.png")
const EYE := preload("res://art/launcher/eye.png")
const EYE_GLOW := preload("res://art/launcher/eye_glow.png")
const GLOW := preload("res://art/effects/moon_glow.tres")
## What a picture covers around its origin, in room units.
const PLATE_AREA := Rect2(-72, -91, 144, 124)
const PAD_AREA := Rect2(-54, -16, 132, 49)
const EYE_AREA := Rect2(-66, -92, 86, 106)
const PLATE_WIDTH := 128.0
const PLATE_COLUMNS := 4
## Pose 0 is pressed down, 1 is at rest, 2 to 13 are the swing.
const LAST_POSE := 13

static func plate(item: CanvasItem, at: Vector2, width: float, direction: float, pose: int, lamp: Color, tint := Color.WHITE) -> void:
	var k := width / PLATE_WIDTH
	var cell := Vector2(PLATE.get_width() / float(PLATE_COLUMNS), PLATE.get_height() / 4.0)
	var source := Rect2(Vector2(pose % PLATE_COLUMNS, floori(pose / float(PLATE_COLUMNS))) * cell, cell)
	item.draw_set_transform(at, 0.0, Vector2(k * direction, k))
	item.draw_texture_rect_region(PLATE, PLATE_AREA, source, tint)
	item.draw_texture_rect_region(PLATE_GLOW, PLATE_AREA, source, lamp)
	item.draw_set_transform(Vector2.ZERO)

static func pad(item: CanvasItem, pressed: bool, lamp: Color, tint := Color.WHITE) -> void:
	var cell := Vector2(PAD.get_width() * 0.5, PAD.get_height())
	var source := Rect2(Vector2(cell.x if pressed else 0.0, 0.0), cell)
	item.draw_texture_rect_region(PAD, PAD_AREA, source, tint)
	item.draw_texture_rect_region(PAD_GLOW, PAD_AREA, source, lamp)

## The eye that watches for moonlight; its lens sits exactly on `target`.
static func eye(item: CanvasItem, target: Vector2, direction: float, lamp: Color, tint := Color.WHITE) -> void:
	item.draw_set_transform(target + Vector2(0, 62.7), 0.0, Vector2(direction, 1.0))
	item.draw_texture_rect(EYE, EYE_AREA, false, tint)
	item.draw_texture_rect(EYE_GLOW, EYE_AREA, false, lamp)
	item.draw_set_transform(Vector2.ZERO)
