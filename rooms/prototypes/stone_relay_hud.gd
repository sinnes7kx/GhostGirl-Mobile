extends "res://ui/hud.gd"
## Wordless prototype HUD. Never records campaign times or grants rewards.
const GUIDANCE_GLOW := preload("res://art/effects/moon_glow.tres")
var _guides: Array[Sprite2D] = []
var _guide_clock := 0.0

func _ready() -> void:
	super._ready()
	# Keep native inscription nodes for editor/debug inspection, but no
	# visible text in play. Works with either version of the relay controller.
	for name_of_socket in ["SocketI","SocketII","SocketIII"]:
		var socket := get_parent().get_node(name_of_socket)
		socket.get_node("Inscription").hide()
		var guide := Sprite2D.new()
		guide.name = "VisualGuidance"
		guide.texture = GUIDANCE_GLOW
		guide.position = Vector2(0,-12)
		guide.scale = Vector2(150,65)/GUIDANCE_GLOW.get_size()
		guide.z_index = -1
		guide.hide()
		socket.add_child(guide)
		_guides.append(guide)
	_sync_guidance(0.0)

func _process(delta: float) -> void:
	super._process(delta)
	if not get_tree().paused:
		_sync_guidance(delta)

func _sync_guidance(delta: float) -> void:
	_guide_clock += delta
	var room = get_parent()
	var next: int = room.charged
	var stone := room.get_node("RelayStone") as Crate
	for i in _guides.size():
		var guide := _guides[i]
		var socket := guide.get_parent() as PressurePlate
		if i == next:
			# Slow breathing glow leads to the next socket; the actual settle
			# clock brightens it before the permanent charge takes over.
			var progress := clampf(float(room._settled)/float(room.SETTLE_SECONDS),0.0,1.0)
			guide.modulate = Color(0.48,0.95,0.75,lerpf(0.22+0.12*(0.5+0.5*sin(_guide_clock*3.0)),0.85,progress))
			guide.show()
		elif i > next and not stone.freeze and socket.pressed and absf(stone.global_position.x-socket.global_position.x)<socket.width*0.5:
			# Wrong socket flashes briefly in warm amber, distinct from the
			# slow green invitation. The next socket remains highlighted.
			guide.modulate = Color(1.0,0.64,0.32,0.18+0.42*pow(0.5+0.5*sin(_guide_clock*8.0),2.0))
			guide.show()
		else:
			guide.hide()

func _on_solved() -> void:
	if StopwatchRecords.ROOMS.has(get_parent().scene_file_path.get_file().get_basename()):
		super._on_solved()
		return
	touch.release_all()
	_hint.hide()
	_sync_guidance(0.0)
