extends Control
## One or more earned Memory Chests, one after another: each drops, shows its odds, opens when she
## uses her hand on it and gives its piece. They are already saved, so leaving at any moment loses
## nothing: whatever is still closed waits in the Parlour.
signal finished
const CHEST := preload("res://props/memory_chest.gd")
const NEW_ITEM := preload("res://ui/new_item.gd")
var sources: Array[String] = []
var chest: Node2D
var panel: RewardPanel
var card: Control
var _host: Node
var _spot: Vector2
var _large := 1.0
var _asking := false
var _got: Dictionary = {}
func _init(earned: Array[String], host: Node, spot: Vector2, large: float = 1.0) -> void:
	name = "ChestOffer"
	sources = earned.duplicate()
	_host = host
	_spot = spot
	_large = large

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	z_index = 11                               # over the chest, also where both share one canvas
	mouse_filter = Control.MOUSE_FILTER_STOP   # nothing underneath is pressed by accident
	panel = RewardPanel.new()
	add_child(panel)
	panel.open_pressed.connect(open)
	panel.keep_pressed.connect(keep)
	_next()

func _next() -> void:
	while not sources.is_empty() and sources[0] not in Cosmetics.chests:
		sources.pop_front()
	if sources.is_empty() or not is_instance_valid(_host):
		_finish()
		return
	chest = CHEST.new()
	chest.position = _spot
	chest.scale = Vector2.ONE * _large
	chest.landed.connect(_ask)
	chest.released.connect(_burst)
	chest.opened.connect(_reveal)
	_host.add_child(chest)

func _ask() -> void:
	var low := chest.get_global_transform_with_canvas().origin.y > get_viewport_rect().size.y * 0.55
	panel.offer(sources[0], sources.size(), low)
	panel.modulate.a = 0.0
	create_tween().tween_property(panel, "modulate:a", 1.0, 0.18)
	_asking = true
	# The key she was still holding when the room ended must not open it for her.
	get_tree().create_timer(0.35).timeout.connect(_focus)

func _focus() -> void:
	if is_inside_tree() and _asking:
		panel.open_button.grab_focus()

func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("hand"):
		if _asking:
			open()
		elif is_instance_valid(chest):
			chest.hurry()

## A tap anywhere while it opens hurries it along: nobody has to wait for the fifth chest.
func _gui_input(event: InputEvent) -> void:
	var press := event as InputEventMouseButton
	if press != null and press.pressed and press.button_index == MOUSE_BUTTON_LEFT and is_instance_valid(chest):
		chest.hurry()

## The floor shakes with it: in a room her camera takes the blow. The great show is the card's.
func _burst(tier: int) -> void:
	var girl := _host.get_node_or_null("Player") if is_instance_valid(_host) else null
	if tier > 0 and girl != null and girl.has_method("kick_camera"):
		girl.kick_camera(Vector2.DOWN, 0.35 + 0.28 * tier)

func open() -> void:
	if not _asking:
		return
	_asking = false
	panel.hide()
	_got = Cosmetics.open_chest(sources.pop_front())
	if _got.is_empty():
		chest.leave()
		_next()
		return
	chest.open(Cosmetics.TIER_COLORS[int(_got.tier)], int(_got.tier))

func _reveal() -> void:
	card = NEW_ITEM.new(str(_got.id), Cosmetics.describe_find(_got), _got)
	add_child(card)
	card.closed.connect(func() -> void:
		chest.leave()
		_next())

func keep() -> void:
	if not _asking:
		return
	_asking = false
	panel.hide()
	chest.leave()
	_finish()

func _finish() -> void:
	finished.emit()
	queue_free()
