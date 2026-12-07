extends RefCounted
## Low-cost layered procedural haze beneath the native title hotspots.
static func attach(canvas: Control) -> void:
	var veil := ColorRect.new()
	veil.name = "TitleMist"
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var material := ShaderMaterial.new()
	material.shader = preload("res://ui/title_mist.gdshader")
	veil.material = material
	canvas.add_child(veil)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	canvas.move_child(veil,1)
