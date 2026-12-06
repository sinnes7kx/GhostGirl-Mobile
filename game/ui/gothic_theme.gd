extends RefCounted
## Shared texture-backed theme; margins keep ornate corners intact.
const PANEL := preload("res://art/ui/panel.png")
const BUTTON := preload("res://art/ui/menu_button.png")
const TITLE := preload("res://art/ui/title.png")
const PAUSE := preload("res://art/ui/pause.png")
const WATCH := preload("res://art/ui/watch.png")

static func style(texture: Texture2D, horizontal: float, vertical: float, tint: Color = Color.WHITE) -> StyleBoxTexture:
	var box := StyleBoxTexture.new()
	box.texture = texture
	box.modulate_color = tint
	box.texture_margin_left = horizontal
	box.texture_margin_right = horizontal
	box.texture_margin_top = vertical
	box.texture_margin_bottom = vertical
	box.content_margin_left = horizontal
	box.content_margin_right = horizontal
	box.content_margin_top = vertical
	box.content_margin_bottom = vertical
	return box

static func panel() -> StyleBoxTexture:
	return style(PANEL, 26.0, 25.0)

static func button() -> StyleBoxTexture:
	return style(BUTTON, 20.0, 10.0)

static func apply_button(b: Button) -> void:
	b.add_theme_stylebox_override("normal", button())
	b.add_theme_stylebox_override("hover", style(BUTTON,20.0,10.0,Color(1.15,1.10,1.16)))
	b.add_theme_stylebox_override("pressed", style(BUTTON,20.0,10.0,Color(0.78,0.68,0.81)))
	b.add_theme_stylebox_override("disabled", style(BUTTON,20.0,10.0,Color(0.65,0.61,0.69,0.65)))
	var focus := style(BUTTON,20.0,10.0,Color(1.25,1.12,1.25))
	focus.draw_center = false
	b.add_theme_stylebox_override("focus", focus)
