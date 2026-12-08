extends Control
## Reference artwork in its original pixel coordinates, with native controls.
## Never stretch the painting or the click regions independently.
const ART := preload("res://ui/menu_art.gd")
const PREFS := preload("res://ui/menu_preferences.gd")
const FEEDBACK := preload("res://ui/menu_feedback.gd")
const PETALS := preload("res://ui/menu_petals.gd")
var canvas: Control
var painting: Texture2D
var available := false
var art_size := Vector2.ZERO
var bottom_space := 0.0
var _sliders: Dictionary = {}
var _values: Dictionary = {}
var _toggle: CheckButton
var _toggle_text: Label
var _toggle_on_x := 599.0
@export var toggle_off_shift := 55.0

func configure(asset: String, extra_bottom: float = 0.0) -> bool:
	var picture := get_node_or_null("Canvas/Painting") as TextureRect
	var chosen := picture.texture if picture!=null and picture.texture!=null else ART.texture(asset)
	return configure_texture(chosen,extra_bottom)

func configure_texture(texture: Texture2D, extra_bottom: float = 0.0) -> bool:
	painting = texture
	if painting==null:
		hide()
		return false
	available = true
	art_size = Vector2(painting.get_size())
	bottom_space = extra_bottom
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	canvas = get_node_or_null("Canvas") as Control
	if canvas==null:
		var shade := ColorRect.new()
		shade.name = "Shade"
		shade.color = Color("100d17")
		shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(shade)
		shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		canvas = Control.new()
		canvas.name = "Canvas"
		add_child(canvas)
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	canvas.size = art_size
	var picture := canvas.get_node_or_null("Painting") as TextureRect
	if picture==null:
		picture = TextureRect.new()
		picture.name = "Painting"
		canvas.add_child(picture)
	picture.texture = painting
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.position = Vector2.ZERO
	picture.size = art_size
	PETALS.attach(canvas)
	resized.connect(_fit)
	_fit()
	return true

func _fit() -> void:
	if not available:
		return
	var fit := minf(maxf(1.0,size.x)/art_size.x,maxf(1.0,size.y-bottom_space)/art_size.y)
	canvas.scale = Vector2.ONE*fit
	canvas.position = (size-Vector2(0,bottom_space)-art_size*fit)*0.5

func painted_button(id: String, rect: Rect2, action: Callable) -> TextureButton:
	var button := canvas.get_node_or_null(id) as TextureButton
	if button==null:
		button = TextureButton.new()
		button.name = id
		canvas.add_child(button)
	else:
		rect = button.get_rect()
	button.tooltip_text = id
	button.ignore_texture_size = true
	button.stretch_mode = TextureButton.STRETCH_SCALE
	var atlas := AtlasTexture.new()
	atlas.atlas = painting
	atlas.region = rect
	atlas.filter_clip = true
	button.texture_normal = atlas
	button.texture_hover = atlas
	button.texture_pressed = atlas
	button.texture_disabled = atlas
	button.focus_mode = Control.FOCUS_ALL
	button.position = rect.position
	button.size = rect.size
	var glow := ShaderMaterial.new()
	glow.shader = preload("res://ui/portrait_button.gdshader")
	glow.set_shader_parameter("button_size",rect.size)
	glow.set_shader_parameter("painted_overlay",true)
	button.material = glow
	FEEDBACK.attach(button)
	if action.is_valid():
		button.pressed.connect(action)
	return button

func text_at(rect: Rect2, value: String, px: int, face: Font = null) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_override("font",face if face!=null else ART.font())
	label.add_theme_font_size_override("font_size",px)
	label.add_theme_color_override("font_color",Color("ead8e4"))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(label)
	label.position = rect.position
	label.size = rect.size
	return label

func build_pause(resume: Callable, settings: Callable, leave: Callable, shop: Callable) -> void:
	painted_button("Continue",Rect2(424,316,360,87),resume)
	painted_button("Settings",Rect2(443,413,343,89),settings)
	painted_button("Leave",Rect2(464,511,319,87),leave)
	painted_button("Shop",Rect2(463,624,346,126),shop)

func build_settings(back: Callable, shop: Callable, wardrobe: Callable, tutorial_changed: Callable = Callable(), advanced: Callable = Callable()) -> void:
	var ys := [251.0,314.0,376.0]
	for i in PREFS.BUSES.size():
		var bus: String = PREFS.BUSES[i]
		var slider := canvas.get_node_or_null(bus+"Slider") as HSlider
		if slider==null:
			slider = HSlider.new()
			slider.name = bus+"Slider"
			canvas.add_child(slider)
			slider.position = Vector2(350,ys[i])
			slider.size = Vector2(343,54)
		slider.max_value = 1.0
		slider.step = 0.01
		ART.style_slider(slider,true)
		var value := canvas.get_node_or_null(bus+"Value") as Label
		if value==null:
			value = text_at(Rect2(686,ys[i],52,54),"",23,ART.font(false))
			value.name = bus+"Value"
		_sliders[bus] = slider
		_values[bus] = value
		slider.drag_started.connect(func() -> void: slider.set_meta("volume_dragging",true))
		slider.value_changed.connect(func(v: float) -> void:
			if bool(slider.get_meta("volume_dragging",false)):
				PREFS.preview_volume(bus,v)
			else:
				PREFS.set_volume(bus,v)
			value.text = "%d%%" % roundi(v*100.0))
		slider.drag_ended.connect(func(_changed: bool) -> void: _commit_drag(slider,bus))
		slider.visibility_changed.connect(func() -> void:
			if not slider.is_visible_in_tree():
				_commit_drag(slider,bus))
		slider.tree_exiting.connect(_commit_drag.bind(slider,bus))
	_toggle = canvas.get_node_or_null("TutorialsToggle") as CheckButton
	if _toggle==null:
		_toggle = CheckButton.new()
		_toggle.name = "TutorialsToggle"
		canvas.add_child(_toggle)
		_toggle.position = Vector2(594,485)
		_toggle.size = Vector2(130,56)
	ART.style_toggle(_toggle,ART.font(),true)
	_toggle_text = canvas.get_node_or_null("TutorialsValue") as Label
	if _toggle_text==null:
		_toggle_text = text_at(Rect2(599,488,64,50),"",23,ART.font(false))
		_toggle_text.name = "TutorialsValue"
	_toggle_on_x = _toggle_text.position.x
	_toggle.toggled.connect(func(on: bool) -> void:
		PREFS.set_tutorials(on)
		_update_toggle_label(on)
		if tutorial_changed.is_valid():
			tutorial_changed.call(on))
	painted_button("Shop",Rect2(99,582,318,95),shop)
	painted_button("Wardrobe",Rect2(424,582,326,95),wardrobe)
	painted_button("Back",Rect2(248,729,329,88),back)
	var extra := get_node_or_null("MoreControls") as Button
	if advanced.is_valid():
		if extra==null:
			extra = Button.new()
			extra.name = "MoreControls"
			extra.text = "More controls"
			add_child(extra)
			extra.anchor_left = 0.5
			extra.anchor_right = 0.5
			extra.anchor_top = 1.0
			extra.anchor_bottom = 1.0
			extra.offset_left = -110
			extra.offset_right = 110
			extra.offset_top = -52
			extra.offset_bottom = -8
		ART.style_button(extra,ART.font())
		extra.show()
		extra.pressed.connect(advanced)
	elif extra!=null:
		extra.hide()
	sync_settings()

func _commit_drag(slider: HSlider,bus: String) -> void:
	if bool(slider.get_meta("volume_dragging",false)):
		slider.set_meta("volume_dragging",false)
		PREFS.set_volume(bus,slider.value)

func sync_settings() -> void:
	for bus: String in _sliders:
		var slider := _sliders[bus] as HSlider
		var value := _values[bus] as Label
		slider.set_value_no_signal(PREFS.volume(bus))
		value.text = "%d%%" % roundi(slider.value*100.0)
	if is_instance_valid(_toggle):
		_toggle.set_pressed_no_signal(PREFS.tutorials())
		_update_toggle_label(_toggle.button_pressed)

func _update_toggle_label(on: bool) -> void:
	_toggle_text.text = "On" if on else "Off"
	_toggle_text.position.x = _toggle_on_x if on else _toggle_on_x+toggle_off_shift
