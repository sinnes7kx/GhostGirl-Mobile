extends RefCounted
## Original artwork from the user's interface references. Always keep
## the buttons, text and values live, independent of decorative textures.
const GOTHIC := preload("res://ui/gothic_theme.gd")
const ROOT := "res://art/menu/"
const SOURCE := preload("res://ui/menu_texture_source.gd")
static var _dark_backdrop: Texture2D
const FEEDBACK := preload("res://ui/menu_feedback.gd")
const ROSE_MOTION := preload("res://ui/menu_slider_motion.gd")
static var _icons: Dictionary = {}
static var _cleaned: Dictionary = {}
# Hold immutable font resources across controls and scene transitions.
static var _faces: Dictionary = {}
static func texture(name: String) -> Texture2D:
	var original := SOURCE.texture(name)
	if original==null or name not in ["menu_button","toggle_on","toggle_off"]:
		return original
	return _clean_silhouette(name,original)

static func backdrop(name: String) -> Texture2D:
	var art := texture(name)
	if art!=null:
		return art
	# Never masquerade a gameplay screenshot as the designed interface.
	if _dark_backdrop==null:
		var image := Image.create_empty(2,2,false,Image.FORMAT_RGBA8)
		image.fill(Color("14101b"))
		_dark_backdrop = ImageTexture.create_from_image(image)
	return _dark_backdrop

static func font(italic: bool = true) -> SystemFont:
	if _faces.has(italic):
		return _faces[italic] as SystemFont
	var face := SystemFont.new()
	face.font_italic = italic
	face.font_names = PackedStringArray(["Cormorant Garamond","Garamond","Georgia","Noto Serif","DejaVu Serif","serif"])
	_faces[italic] = face
	return face

static func style_button(button: Button,face: Font) -> void:
	button.add_theme_font_override("font",face)
	button.add_theme_font_size_override("font_size",27)
	button.add_theme_color_override("font_color",Color("eee3ec"))
	button.add_theme_color_override("font_hover_color",Color("eee3ec"))
	button.add_theme_color_override("font_pressed_color",Color("e2d6e8"))
	button.add_theme_color_override("font_disabled_color",Color("8d8297"))
	var art := texture("menu_button")
	if art==null:
		art = GOTHIC.BUTTON
	for state in ["normal","hover","pressed","hover_pressed","disabled","focus"]:
		var tint := Color.WHITE
		match state:
			"hover": tint = Color.WHITE
			"pressed": tint = Color(1.12,0.91,1.10) if button.toggle_mode else Color(0.82,0.74,0.90)
			"disabled": tint = Color(0.62,0.60,0.69,0.72)
			"focus": tint = Color(1.04,1.02,1.04)
		var style := GOTHIC.style(art,minf(76.0,art.get_width()*0.22),minf(32.0,art.get_height()*0.40),tint)
		style.content_margin_left = 28.0
		style.content_margin_right = 28.0
		style.content_margin_top = 6.0
		style.content_margin_bottom = 6.0
		if state=="focus":
			button.add_theme_stylebox_override(state,StyleBoxEmpty.new())
		else:
			button.add_theme_stylebox_override(state,style)
	FEEDBACK.attach(button)

## Quiet record/card surfaces: never stretch a rose frame across a short row.
static func record_row(accent: Color = Color("ac789e")) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = Color("19141f",0.86)
	box.border_color = Color(accent,0.55)
	box.set_border_width_all(1)
	box.set_corner_radius_all(7)
	box.content_margin_left = 14.0
	box.content_margin_right = 14.0
	box.content_margin_top = 8.0
	box.content_margin_bottom = 8.0
	return box

static func _asset(name: String,fallback: Texture2D) -> Texture2D:
	var result := texture(name)
	return result if result!=null else fallback

static func _small_icon(name: String,source: Texture2D,extent: Vector2i) -> Texture2D:
	var key := name+str(extent)
	if _icons.has(key):
		return _icons[key] as Texture2D
	var image := source.get_image()
	if image==null:
		return source
	if image.is_compressed() and image.decompress()!=OK:
		return source
	var dimensions := Vector2(image.get_size())
	var fit := minf(1.0,minf(float(extent.x)/dimensions.x,float(extent.y)/dimensions.y))
	if fit<1.0:
		image.resize(maxi(1,roundi(dimensions.x*fit)),maxi(1,roundi(dimensions.y*fit)),Image.INTERPOLATE_LANCZOS)
	var result := ImageTexture.create_from_image(image)
	_icons[key] = result
	return result

static func _focus() -> StyleBoxTexture:
	var box := GOTHIC.style(_asset("menu_button",GOTHIC.BUTTON),20,10,Color(1.28,1.08,1.22))
	box.draw_center = false
	box.content_margin_left = 0.0
	box.content_margin_right = 0.0
	box.content_margin_top = 0.0
	box.content_margin_bottom = 0.0
	return box

static func _rail(name: String,tint: Color) -> StyleBoxTexture:
	var source := _asset(name,GOTHIC.BUTTON)
	var box := GOTHIC.style(source, minf(8.0,source.get_width()*0.22),minf(6.0,source.get_height()*0.3),tint)
	box.content_margin_top = 5.0
	box.content_margin_bottom = 5.0
	return box

static func style_slider(slider: HSlider, reference_pixels: bool = false) -> void:
	slider.add_theme_stylebox_override("slider",_rail("slider_track",Color.WHITE))
	slider.add_theme_stylebox_override("grabber_area",_rail("slider_fill",Color.WHITE))
	slider.add_theme_stylebox_override("grabber_area_highlight",_rail("slider_fill",Color(1.18,1.09,1.14)))
	var rose := _asset("slider_rose",GOTHIC.WATCH)
	if not reference_pixels or texture("slider_rose")==null:
		rose = _small_icon("slider_rose",rose,Vector2i(44,44))
	slider.add_theme_icon_override("grabber",rose)
	slider.add_theme_icon_override("grabber_highlight",rose)
	slider.add_theme_icon_override("grabber_disabled",rose)
	slider.add_theme_stylebox_override("focus",StyleBoxEmpty.new())
	slider.custom_minimum_size.y = maxf(slider.custom_minimum_size.y,48.0)
	if not slider.has_meta("ethereal_feedback"):
		slider.set_meta("ethereal_feedback",true)
		slider.drag_ended.connect(func(changed: bool) -> void:
			if changed:
				FEEDBACK.play_note(slider,"option"))
	if texture("slider_rose")!=null:
		slider.set_meta("reference_pixels",reference_pixels)
		ROSE_MOTION.attach(slider)

static func style_toggle(toggle: CheckButton,face: Font,reference_pixels: bool = false) -> void:
	toggle.add_theme_font_override("font",face)
	toggle.add_theme_font_size_override("font_size",24)
	toggle.add_theme_color_override("font_color",Color("eee3ec"))
	var on := _asset("toggle_on",GOTHIC.BUTTON)
	var off := _asset("toggle_off",GOTHIC.PANEL)
	if not reference_pixels or texture("toggle_on")==null or texture("toggle_off")==null:
		on = _small_icon("toggle_on",on,Vector2i(110,48))
		off = _small_icon("toggle_off",off,Vector2i(110,48))
	for suffix in ["","_disabled"]:
		toggle.add_theme_icon_override("checked"+suffix,on)
		toggle.add_theme_icon_override("unchecked"+suffix,off)
	for state in ["normal","hover","pressed","disabled","focus","hover_pressed"]:
		toggle.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	# The toggle already has an alpha silhouette; no second frame.
	toggle.custom_minimum_size.y = maxf(toggle.custom_minimum_size.y,56.0)
	FEEDBACK.attach(toggle)

static func style_dropdown(option: OptionButton,face: Font) -> void:
	style_button(option,face)
	option.add_theme_font_size_override("font_size",23)
	var arrow := texture("dropdown_arrow")
	if arrow!=null:
		option.add_theme_icon_override("arrow",arrow)
	option.add_theme_constant_override("arrow_margin",20)
	var popup := option.get_popup()
	popup.add_theme_font_override("font",face)
	popup.add_theme_font_size_override("font_size",23)
	popup.add_theme_color_override("font_color",Color("eee3ec"))
	popup.add_theme_color_override("font_hover_color",Color("fff0fa"))
	popup.add_theme_stylebox_override("panel",GOTHIC.panel())
	var selection := record_row(Color("ca9dbb"))
	selection.bg_color = Color("413043",0.86)
	popup.add_theme_stylebox_override("hover",selection)
	popup.add_theme_constant_override("v_separation",10)

static func style_heading(label: Label,face: Font) -> void:
	label.add_theme_font_override("font",face)
	label.add_theme_color_override("font_color",Color("f4e3ed"))
	label.add_theme_color_override("font_outline_color",Color("120d17"))
	label.add_theme_constant_override("outline_size",1)
	label.add_theme_color_override("font_shadow_color",Color(0.04,0.02,0.07,0.48))
	label.add_theme_constant_override("shadow_offset_x",2)
	label.add_theme_constant_override("shadow_offset_y",2)
	label.add_theme_constant_override("shadow_outline_size",1)

static func style_tree(root: Node,face: Font) -> void:
	for node in root.find_children("*","Control",true,false):
		if node is CheckButton:
			style_toggle(node,face)
		elif node is OptionButton:
			style_dropdown(node,face)
		elif node is HSlider:
			style_slider(node)
		elif node is Button:
			style_button(node,face)
		elif node is Label:
			node.add_theme_font_override("font",face if node.name=="Title" else font(false))
			node.add_theme_color_override("font_color",Color("f0e5f1"))
		elif node is VScrollBar:
			node.add_theme_stylebox_override("scroll",_rail("slider_track",Color(1,1,1,0.65)))
			node.add_theme_stylebox_override("grabber",GOTHIC.style(GOTHIC.BUTTON,4,8))
			node.add_theme_stylebox_override("grabber_highlight",GOTHIC.style(GOTHIC.BUTTON,4,8,Color(1.2,1.08,1.15)))
			node.add_theme_stylebox_override("grabber_pressed",GOTHIC.style(GOTHIC.BUTTON,4,8))

## Remove the original extraction matte outside the ornament. Preserve source
## pixels inside the actual rose capsule and the fine bright metal flourishes.
## Cache the result; no per-frame CPU image processing.
static func _clean_silhouette(name: String,source: Texture2D) -> Texture2D:
	if _cleaned.has(name):
		return _cleaned[name] as Texture2D
	var image := source.get_image()
	if image==null:
		return source
	if image.is_compressed() and image.decompress()!=OK:
		return source
	image.convert(Image.FORMAT_RGBA8)
	var extent := Vector2(image.get_size())
	var button := name=="menu_button"
	var left := 41.0 if button else 8.0
	var right := 433.0 if button else 122.0
	var half_height := 37.5 if button else 20.0
	var center_y := 54.0 if button else 27.0
	var native := Vector2(460,103) if button else Vector2(130,56)
	for y in image.get_height():
		for x in image.get_width():
			var ink := image.get_pixel(x,y)
			if ink.a<=0.0:
				continue
			var at := Vector2(x,y)*native/extent
			var center_x := clampf(at.x,left+half_height,right-half_height)
			var signed_distance := Vector2(at.x-center_x,at.y-center_y).length()-half_height
			var inside := 1.0-smoothstep(-1.0,2.4,signed_distance)
			var lum := ink.r*0.299+ink.g*0.587+ink.b*0.114
			# The decorative ends and crest are brighter than the matte.
			var ornament := smoothstep(0.31,0.53,lum) if button else 0.0
			ink.a *= maxf(inside,ornament)
			image.set_pixel(x,y,ink)
	var result := ImageTexture.create_from_image(image)
	_cleaned[name] = result
	return result
