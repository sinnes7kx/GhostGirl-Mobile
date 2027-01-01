class_name PressurePlate
extends Area2D

## Momentary floor switch. Position is the plate's top centre.

signal changed(pressed: bool)

@export var width := 120.0
@export var surface_texture: Texture2D

@export_enum("Gothic", "Aztec")
var prop_biome := "Gothic"

@export var player_can_activate := true

const PAINT := preload("res://art/biome_prop_paint.gd")
const LIGHT := preload("res://effects/interaction_light.gd")

var _plate_paint: Texture2D

var pressed := false
var _contact_light := 0.0
var _activation_flash := 0.0

var _glow: Node2D


func _ready() -> void:
	_plate_paint = PAINT.art(
		"plate",
		prop_biome,
		surface_texture
	)

	monitoring = true

	collision_mask = 4 | 32 | (
		2 if player_can_activate else 0
	)

	# Create the collision shape if the scene does not contain one.
	var shape := get_node_or_null(
		"CollisionShape2D"
	) as CollisionShape2D

	if shape == null:
		shape = CollisionShape2D.new()
		shape.name = "CollisionShape2D"
		add_child(shape)

	var rectangle := RectangleShape2D.new()
	rectangle.size = Vector2(width, 24.0)

	shape.shape = rectangle
	shape.position = Vector2(0.0, -12.0)

	# Create the activation glow.
	_glow = Node2D.new()
	_glow.name = "ActivationGlow"
	_glow.z_index = 1

	var material := CanvasItemMaterial.new()
	material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

	_glow.material = material
	_glow.draw.connect(_draw_activation)

	add_child(_glow)

	set_process(false)


func _physics_process(_delta: float) -> void:
	_refresh()


func _refresh() -> void:
	var should_be_pressed := false

	for body in get_overlapping_bodies():

		if not is_instance_valid(body):
			continue

		# Heavy objects can always activate the plate.
		if body.is_in_group("heavy"):
			should_be_pressed = true
			break

		# The player can activate it when enabled.
		if player_can_activate and body is Player:
			var player := body as Player

			var feet := to_local(
				player.global_position
			)

			if (
				player.is_on_floor()
				and not player._fading
				and absf(feet.x) <= width * 0.5
				and absf(feet.y) <= 9.0
			):
				should_be_pressed = true
				break

	if should_be_pressed == pressed:
		return

	pressed = should_be_pressed

	_activation_flash = 1.0 if pressed else 0.0

	set_process(true)

	GameplayFeedback.play_at(
		self,
		"plate" if pressed else "plate_release",
		global_position,
		1.0,
		false
	)

	changed.emit(pressed)

	queue_redraw()
	_glow.queue_redraw()


func _process(delta: float) -> void:
	var target := 1.0 if pressed else 0.0

	_contact_light = LIGHT.approach(
		_contact_light,
		target,
		delta,
		0.16 if pressed else 0.40
	)

	_activation_flash = move_toward(
		_activation_flash,
		0.0,
		delta / 0.32
	)

	queue_redraw()

	if is_instance_valid(_glow):
		_glow.queue_redraw()

	if (
		is_equal_approx(_contact_light, target)
		and _activation_flash <= 0.0
	):
		_contact_light = target
		set_process(false)


func _draw_activation() -> void:
	var light := smoothstep(
		0.0,
		1.0,
		_contact_light
	)

	var active_color := (
		Color("8df5cb")
		if prop_biome == "Aztec"
		else Color("ffc36d")
	)

	var idle_color := (
		Color("879ce0")
		if player_can_activate
		else Color("b49a7c")
	)

	var tint := idle_color.lerp(active_color, light)

	var y := lerpf(-5.0, 1.0, light)

	LIGHT.halo(
		_glow,
		Vector2(0.0, y),
		Vector2(width * 1.65, 66.0),
		tint,
		0.08 + light * 0.65 + _activation_flash * 0.23
	)

	LIGHT.halo(
		_glow,
		Vector2(0.0, y + 1.0),
		Vector2(width * 1.18, 13.0),
		tint,
		0.18 + light * 0.72
	)

	for side in [-1.0, 1.0]:
		LIGHT.halo(
			_glow,
			Vector2(width * 0.40 * side, y),
			Vector2(26.0, 22.0),
			tint,
			0.10 + light * 0.8
		)

	if _activation_flash > 0.0:
		LIGHT.halo(
			_glow,
			Vector2(0.0, y),
			Vector2(width * 1.25, 28.0),
			Color("fff0d0"),
			_activation_flash * 0.72
		)


func _draw() -> void:
	var light := smoothstep(
		0.0,
		1.0,
		_contact_light
	)

	var y := lerpf(-4.0, 2.0, light)

	var image: Texture2D = _plate_paint

	if image == null:
		image = PAINT.art(
			"plate",
			prop_biome,
			surface_texture
		)

	# Avoid passing a null texture to draw_texture_rect().
	if image == null:
		return

	var rect := Rect2(
		-width * 0.5,
		y - 10.0,
		width,
		18.0
	)

	if (
		surface_texture == null
		and PAINT.installed("plate", prop_biome) == image
	):
		rect = PAINT.plate_rect(
			image,
			width,
			lerpf(0.0, 6.0, light)
		)

	draw_texture_rect(
		image,
		rect,
		false,
		Color.WHITE.lerp(
			Color(1.12, 1.08, 0.96),
			light
		)
	)
