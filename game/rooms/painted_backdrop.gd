@tool
extends TextureRect
## Keep original aspect; crop only the excess outside the room rectangle.
## A preferred external painting is optional until the binary pack is installed.
@export_file("*.webp") var preferred_painting := ""
func _ready() -> void:
	stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not preferred_painting.is_empty() and ResourceLoader.exists(preferred_painting):
		var art := ResourceLoader.load(preferred_painting) as Texture2D
		if art!=null:
			texture = art
	visible = texture!=null
