extends Control
## Native HSlider still handles touch, keyboard, range and signals.
## Only the painted rose/fill follows a frame-rate independent short easing.
var slider: HSlider
var displayed := 0.0
var _glow := 0.0
var _dragging := false

static func attach(target: HSlider) -> void:
	if target.has_node("RoseMotion"):
		return
	var overlay := Control.new()
	overlay.set_script(load("res://ui/menu_slider_motion.gd"))
	overlay.name = "RoseMotion"
	target.add_child(overlay)

func _ready() -> void:
	slider = get_parent() as HSlider
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	displayed = slider.value
	# self_modulate does not affect children. Native input remains enabled.
	slider.self_modulate = Color(1,1,1,0)
	slider.drag_started.connect(func() -> void: _dragging = true)
	slider.drag_ended.connect(func(_changed: bool) -> void: _dragging = false)
	# Parent visibility_changed can fire before inherited child visibility updates.
	slider.visibility_changed.connect(_visibility)
	visibility_changed.connect(_visibility)
	_visibility()

func _visibility() -> void:
	var active := is_instance_valid(slider) and slider.is_visible_in_tree() and visible
	if active:
		displayed = slider.value
	else:
		_dragging = false
		_glow = 0.0
	set_process(active)
	queue_redraw()

func _process(delta: float) -> void:
	if not is_visible_in_tree() or not slider.is_visible_in_tree():
		_visibility()
		return
	displayed = lerpf(displayed,slider.value,1.0-exp(-delta*35.0))
	if absf(displayed-slider.value)<0.0005:
		displayed = slider.value
	var target := 1.0 if _dragging else (0.50 if slider.has_focus() or Rect2(Vector2.ZERO,slider.size).has_point(slider.get_local_mouse_position()) else 0.0)
	_glow = lerpf(_glow,target,1.0-exp(-delta*15.0))
	queue_redraw()

func _draw() -> void:
	if not is_instance_valid(slider) or size.x<1.0 or size.y<1.0:
		return
	var rose := slider.get_theme_icon("grabber")
	var rail := slider.get_theme_stylebox("slider")
	var fill := slider.get_theme_stylebox("grabber_area")
	if rose==null or rail==null or fill==null:
		return
	var native := bool(slider.get_meta("reference_pixels",false))
	var thumb := minf(52.0 if native else 44.0,minf(float(rose.get_width()),size.y))
	var left := thumb*0.5
	var width := maxf(1.0,size.x-thumb)
	var fraction := clampf((displayed-slider.min_value)/maxf(slider.max_value-slider.min_value,0.0001),0.0,1.0)
	var cx := left+width*fraction
	var center := size.y*0.5
	var rail_height := 18.0 if native else 16.0
	var track_rect := Rect2(left,center-rail_height*0.5,width,rail_height)
	draw_style_box(rail,track_rect)
	if fraction>0.0:
		draw_style_box(fill,Rect2(left,track_rect.position.y,maxf(1.0,width*fraction),rail_height))
	if _glow>0.02:
		for i in 4:
			draw_circle(Vector2(cx,center),thumb*(0.53+0.12*i),Color(1.0,0.43,0.73,_glow*0.022))
	var dimensions := Vector2(thumb,thumb*float(rose.get_height())/maxf(1.0,float(rose.get_width())))
	draw_texture_rect(rose,Rect2(Vector2(cx,center)-dimensions*0.5,dimensions),false,Color(1.0+_glow*0.12,1.0,1.0+_glow*0.10))
	if slider.has_focus():
		draw_arc(Vector2(cx,center),thumb*0.55,0.0,TAU,32,Color(1.0,0.73,0.89,0.5),1.0,true)
