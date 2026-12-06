extends RefCounted
## Optional imported artwork from the user's interface references. Always keep
## the buttons, text and values live, independent of decorative textures.
const GOTHIC := preload("res://ui/gothic_theme.gd")
const ROOT := "res://art/menu/"
static func texture(name: String) -> Texture2D:
	var path := ROOT+name+".webp"
	return load(path) as Texture2D if ResourceLoader.exists(path) else null

static func backdrop(name: String) -> Texture2D:
	var art := texture(name)
	return art if art!=null else load("res://art/weighed_door/hall_background.jpg") as Texture2D

static func font() -> SystemFont:
	var face := SystemFont.new()
	face.font_names = PackedStringArray(["Cormorant Garamond","Garamond","Georgia","Noto Serif","DejaVu Serif","serif"])
	face.font_italic = true
	return face

static func style_button(button: Button,face: Font) -> void:
	button.add_theme_font_override("font",face)
	button.add_theme_font_size_override("font_size",27)
	button.add_theme_color_override("font_color",Color("eee3ec"))
	button.add_theme_color_override("font_hover_color",Color("fff1fa"))
	button.add_theme_color_override("font_pressed_color",Color("e2d6e8"))
	button.add_theme_color_override("font_disabled_color",Color("8d8297"))
	var art := texture("menu_button")
	if art==null:
		GOTHIC.apply_button(button)
		return
	for state in ["normal","hover","pressed","disabled","focus"]:
		var tint := Color.WHITE
		match state:
			"hover": tint = Color(1.22,1.10,1.22)
			"pressed": tint = Color(0.82,0.74,0.90)
			"disabled": tint = Color(0.62,0.60,0.69,0.72)
			"focus": tint = Color(1.3,1.15,1.3)
		var style := GOTHIC.style(art,44.0,12.0,tint)
		style.content_margin_left = 18.0
		style.content_margin_right = 18.0
		style.content_margin_top = 6.0
		style.content_margin_bottom = 6.0
		if state=="focus":
			style.draw_center = false
		button.add_theme_stylebox_override(state,style)
