@tool
extends RefCounted
## Painted fittings shared by the props and the room dressings, so no moon
## seal, rail or lens has to be put together from circles and lines. The first
## five pictures come from tools/level_art/launcher.py, the rest were painted
## for the Hall of Reflections and the Weighed Door.
const OPTICS := preload("res://art/reflections/optics_source.gd")
const CANDLE := preload("res://art/launcher/candle.png")
const SEAL := preload("res://art/launcher/seal.png")
const SEAL_GLOW := preload("res://art/launcher/seal_glow.png")
const TRACERY := preload("res://art/launcher/tracery.png")
const HOOP := preload("res://art/launcher/hoop.png")
const MOON := preload("res://art/launcher/moon.png")
const GLOW := preload("res://art/effects/moon_glow.tres")
const BARS := preload("res://art/weighed_door/gate_bars.png")
## Half the side of a picture, in the units its shape was made in.
const SEAL_HALF := 40.0
const SEAL_RADIUS := 27.0
const TRACERY_HALF := 102.0
const TRACERY_RADIUS := 99.0
const HOOP_HALF := 52.0
const HOOP_RADIUS := 47.0
const MOON_HALF := 34.0
const MOON_RADIUS := 30.0
## One bar of the gate, free of its cross rails, and where one is riveted on.
const BAR := Rect2(4, 118, 24, 280)
const BALUSTRADE_ASPECT := 454.0 / 152.0
const RAILING_ASPECT := 450.0 / 84.0

static var _optics := {}

static func optic(key: String) -> Texture2D:
	if not _optics.has(key):
		_optics[key] = OPTICS.texture(key)
	return _optics[key]

static func _square(item: CanvasItem, picture: Texture2D, at: Vector2, half: float, tint: Color) -> void:
	item.draw_texture_rect(picture, Rect2(at - Vector2(half, half), Vector2(half, half) * 2.0), false, tint)

## A medallion of `radius`. `lit` runs from 0 (asleep) to 1; the crescent takes `ink`.
static func seal(item: CanvasItem, at: Vector2, radius: float, ink: Color, lit: float, metal := Color.WHITE) -> void:
	var half := radius * SEAL_HALF / SEAL_RADIUS
	if lit > 0.0:
		_square(item, GLOW, at, half * 1.7, Color(ink, 0.42 * lit))
	_square(item, SEAL, at, half, metal)
	_square(item, SEAL_GLOW, at, half, Color(ink, lerpf(0.34, 1.0, lit) * ink.a))

## The same without its halo or a place of its own, for a seal that is being turned.
static func seal_flat(item: CanvasItem, radius: float, ink: Color) -> void:
	var half := radius * SEAL_HALF / SEAL_RADIUS
	_square(item, SEAL, Vector2.ZERO, half, Color.WHITE)
	_square(item, SEAL_GLOW, Vector2.ZERO, half, ink)

static func tracery(item: CanvasItem, at: Vector2, radius: float, tint: Color) -> void:
	_square(item, TRACERY, at, radius * TRACERY_HALF / TRACERY_RADIUS, tint)

static func moon(item: CanvasItem, at: Vector2, radius: float, tint: Color) -> void:
	_square(item, MOON, at, radius * MOON_HALF / MOON_RADIUS, tint)

## A ring seen at a slant: `size` is its half width and half height.
static func hoop(item: CanvasItem, at: Vector2, size: Vector2, turn: float, tint: Color) -> void:
	item.draw_set_transform(at, turn, size / HOOP_RADIUS)
	_square(item, HOOP, Vector2.ZERO, HOOP_HALF, tint)
	item.draw_set_transform(Vector2.ZERO)

## The lamp head of the Hall's emitter, off its pillar, looking along `axis`.
static func lens(item: CanvasItem, at: Vector2, axis: Vector2, size: float, tint: Color) -> void:
	# Never upside down: it is mirrored to look left.
	var mirrored := axis.x < -0.5
	item.draw_set_transform(at, 0.0 if mirrored else axis.angle(), Vector2(-1.0 if mirrored else 1.0, 1.0))
	item.draw_texture_rect_region(optic("emitter"), Rect2(-size * 0.60, -size * 0.60, size, size), Rect2(0, 0, 233, 233), tint)
	item.draw_set_transform(Vector2.ZERO)

## An iron bar of the gate between two points, repeated along its length.
static func strut(item: CanvasItem, from: Vector2, to: Vector2, width: float, tint := Color.WHITE) -> void:
	var length := from.distance_to(to)
	var piece := width * BAR.size.y / BAR.size.x
	item.draw_set_transform(from, (to - from).angle() - PI * 0.5)
	var y := 0.0
	while y < length - 0.01:
		var h := minf(piece, length - y)
		item.draw_texture_rect_region(BARS, Rect2(-width * 0.5, y, width, h), Rect2(BAR.position, Vector2(BAR.size.x, BAR.size.y * h / piece)), tint)
		y += h
	item.draw_set_transform(Vector2.ZERO)

## The same straight down or, if `lying`, straight right.
static func bar(item: CanvasItem, from: Vector2, length: float, width: float, tint := Color.WHITE, lying := false) -> void:
	strut(item, from, from + (Vector2(length, 0) if lying else Vector2(0, length)), width, tint)

static func _repeat(item: CanvasItem, picture: Texture2D, aspect: float, rect: Rect2, tint: Color) -> void:
	var count := maxi(1, roundi(rect.size.x / (rect.size.y * aspect)))
	var step := rect.size.x / float(count)
	for i in count:
		item.draw_texture_rect(picture, Rect2(rect.position + Vector2(step * float(i), 0), Vector2(step, rect.size.y)), false, tint)

## The silver railing, repeated a whole number of times over the width of `rect`.
static func railing(item: CanvasItem, rect: Rect2, tint: Color) -> void:
	_repeat(item, optic("lift_deck"), RAILING_ASPECT, rect, tint)

static func balustrade(item: CanvasItem, rect: Rect2, tint: Color) -> void:
	_repeat(item, optic("grille"), BALUSTRADE_ASPECT, rect, tint)

## The router's mirror: the frame without its foot, and the blade at `angle`.
static func mirror(item: CanvasItem, angle: float) -> void:
	item.draw_texture_rect(GLOW, Rect2(-58, -58, 116, 116), false, Color(0.77, 0.60, 1.0, 0.34))
	item.draw_texture_rect_region(optic("mirror_frame"), Rect2(-49, -53, 98, 99), Rect2(0, 0, 420, 424))
	item.draw_set_transform(Vector2.ZERO, angle)
	item.draw_texture_rect(optic("mirror_blade"), Rect2(-36, -10, 72, 20), false, Color(1.12, 1.06, 1.16))
	item.draw_set_transform(Vector2.ZERO)

static func candle(item: CanvasItem, foot: Vector2, tint: Color) -> void:
	item.draw_texture_rect(CANDLE, Rect2(foot + Vector2(-7, -27), Vector2(14, 30)), false, tint)
