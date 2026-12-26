extends CanvasLayer
## "New record!" with the time and what was shaved off it. It rides above the veil between
## rooms, so it is never waited for: it bursts in, gleams, and drops away.
const GLOW := preload("res://art/effects/moon_glow.tres")
const ART := preload("res://ui/menu_art.gd")
const PAINTED := preload("res://art/painted_texture_source.gd")
const LORA := preload("res://art/fonts/Lora.ttf")
const RISE := 0.50
const STAY := 1.75
const DROP := 0.20
var clock := 0.0
var time_text := ""
var saved_text := ""
var _paint: Control

static func celebrate(tree: SceneTree, ms: int, before: int) -> CanvasLayer:
	var flash := (load("res://ui/record_flash.gd") as GDScript).new() as CanvasLayer
	flash.set("time_text", StopwatchRecords.format_time(ms))
	flash.set("saved_text", "−%.3f s" % (float(before - ms) / 1000.0))
	tree.root.add_child(flash)
	GameplayFeedback.play_over(tree, "record")
	return flash

func _ready() -> void:
	name = "RecordFlash"
	layer = 125
	process_mode = Node.PROCESS_MODE_ALWAYS
	_paint = Control.new()
	_paint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_paint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_paint.draw.connect(_draw_flash)
	add_child(_paint)

func _process(delta: float) -> void:
	clock += delta
	if clock >= RISE + STAY + DROP:
		queue_free()
	_paint.queue_redraw()

func _draw_flash() -> void:
	var screen := _paint.size
	var unit := clampf(screen.y / 720.0, 0.6, 1.6)
	var grow := 1.0 - exp(-clock * 11.0) * cos(clock * 15.0)
	var leave := clampf((clock - RISE - STAY) / DROP, 0.0, 1.0)
	var light := 1.0 - leave * leave
	var at := Vector2(screen.x * 0.5, screen.y * 0.36 + (sin(clock * 2.2) * 3.0 + leave * leave * 260.0) * unit)
	var flash := clampf(1.0 - clock / 0.28, 0.0, 1.0)
	var glow := Vector2(760, 330) * unit * (grow + flash * 0.8)
	_paint.draw_texture_rect(GLOW, Rect2(at - glow * 0.5, glow), false, Color(0.10, 0.05, 0.16, 0.85 * light))
	_paint.draw_texture_rect(GLOW, Rect2(at - glow * 0.5, glow), false, Color(1.0, 0.74, 0.62, (0.34 + 0.6 * flash) * light))
	for i in (18 if grow > 0.02 else 0):
		var angle := float(i) * TAU / 18.0 + clock * 0.16
		var ray := Vector2(cos(angle) * 400.0, sin(angle) * 190.0) * unit * grow * (0.72 + 0.28 * sin(clock * 3.0 + float(i) * 2.2))
		var side := Vector2.from_angle(angle + PI * 0.5) * 9.0 * unit
		_paint.draw_polygon(PackedVector2Array([at - side, at + ray, at + side]), PackedColorArray([Color(1, 0.88, 0.76, 0.20 * light), Color(1, 0.7, 0.7, 0), Color(1, 0.88, 0.76, 0.20 * light)]))
	_petals(at, unit, light)
	_line("New record!", ART.font(true), 46, at + Vector2(0, -44) * unit, Color("ffe0c4"), grow, light, unit)
	_line(time_text, LORA, 60, at + Vector2(0, 24) * unit, Color.WHITE, grow, light, unit)
	_line(saved_text, LORA, 28, at + Vector2(0, 66) * unit, Color("ffd3dd"), 1.0 - exp(-maxf(0.0, clock - 0.25) * 9.0), light, unit)

func _petals(at: Vector2, unit: float, light: float) -> void:
	var petal := PAINTED.particle("trail_rose_petals")
	if petal == null:
		return
	var dims := petal.get_size()
	for i in 26:
		var angle := float(i) * 2.399
		var out := (1.0 - exp(-clock * 3.2)) * (190.0 + 210.0 * absf(sin(float(i) * 4.3)))
		var p := at + Vector2(cos(angle) * out, sin(angle) * out * 0.55 + 46.0 * clock * clock) * unit
		var extent := dims / maxf(dims.x, dims.y) * (13.0 + 9.0 * absf(sin(float(i) * 7.1))) * unit
		_paint.draw_set_transform(p, clock * (1.5 + sin(float(i))) + float(i), Vector2(1.0, 0.4 + 0.6 * absf(sin(clock * 3.0 + float(i)))))
		_paint.draw_texture_rect(petal, Rect2(-extent * 0.5, extent), false, Color(1, 1, 1, light * clampf(1.5 - clock / 1.6, 0.0, 1.0)))
	_paint.draw_set_transform(Vector2.ZERO)

func _line(text: String, face: Font, size_px: int, at: Vector2, ink: Color, grow: float, light: float, unit: float) -> void:
	var px := roundi(size_px * unit)
	var width := face.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	_paint.draw_set_transform(at, 0.0, Vector2.ONE * maxf(0.01, grow))
	var pen := Vector2(-width * 0.5, px * 0.34)
	_paint.draw_string_outline(face, pen, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, roundi(7 * unit), Color(0.10, 0.05, 0.16, 0.9 * light))
	_paint.draw_string(face, pen, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(ink, light))
	_paint.draw_set_transform(Vector2.ZERO)
