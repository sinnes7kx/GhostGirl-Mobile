class_name Room
extends Node2D
## A puzzle room: draws the moonlit hall behind its children and reports when it is solved.

signal solved
const BACKDROP_FIT := preload("res://effects/backdrop_fit.gd")
const PAINTED_SURFACES := preload("res://art/painted_surfaces.gd")
const WALL_CATWALK := preload("res://art/wall_catwalk.gd")

@export_enum("Gothic","Aztec","Lucid") var biome := "Gothic"
@export var room_name := "The Weighed Door"
@export var bounds := Rect2i(0, 0, 1600, 720)
@export var pits: Array[Rect2] = []  ## drawn as dark spike pits
@export var camera_bounds := Rect2i()
@export_range(0.75, 2.0) var camera_zoom := 1.0
## Largest fraction of an authored cover painting that may be cropped away.
@export_range(0.0, 0.25, 0.005) var max_cover_crop := 0.12
@export_group("Fallback Backdrop")
## Tints for the painted masonry hall drawn behind rooms without a painting.
@export var backdrop_wall_tint := Color(0.58, 0.53, 0.68)
@export var backdrop_glass_tint := Color(0.80, 0.80, 0.98)
## Per bay, repeating: "W" window, "-" plain masonry for set-pieces.
@export var backdrop_window_pattern := ""
@export_group("")
@export_group("Catwalks")
@export var wall_catwalks_enabled := true
@export_group("")
var is_solved := false
## Reset on every scene attempt; previous collections cannot qualify a run.
var route_qualified := false
## Finished without doing what the room asked, such as swinging over its closed gate.
var off_route := false
## The first time she gets out off the route, a random Memory Chest piece comes with it.
@export var shortcut_surprise := false

func finishes_off_route() -> bool:
	var gate := get_node_or_null("Gate") as Gate
	return gate != null and not gate.is_open

func qualify_route() -> void:
	route_qualified = true

func watch_count() -> String:
	var watch := get_node_or_null("HiddenWatch")
	if watch == null:
		return ""
	return "1/1" if bool(watch.get("collected")) else "0/1"


func _ready() -> void:
	PAINTED_SURFACES.prepare(self)
	_install_wall_catwalks()
	# Keep authored world-space painting rectangles and collision coordinates.
	# Lantern Bride has an exact-ratio, intentionally aligned cover painting.
	for child in get_children():
		if child is TextureRect and String(child.name).ends_with("Painting"):
			var painting := child as TextureRect
			# An authored cover painting stays cover when it loses at most
			# `max_cover_crop` of its width/height: a slight crop reads far better
			# than letterbox bands filled with smeared edge colour.
			var keep_cover := painting.stretch_mode==TextureRect.STRETCH_KEEP_ASPECT_COVERED and painting.texture!=null and BACKDROP_FIT.cover_crop(painting.size,Vector2(painting.texture.get_size()))<=max_cover_crop
			BACKDROP_FIT.attach(painting,keep_cover)
	var player := get_node_or_null("Player") as Player
	if player:
		player.set_camera_limits(camera_bounds if camera_bounds.has_area() else bounds, camera_zoom)
	var exit := get_node_or_null("Exit") as Zone
	if exit:
		exit.player_entered.connect(_on_exit)

## Only elevated static horizontal blocks qualify; floor banks, walls and
## moving puzzle mechanisms retain their original presentation and collision.
func _install_wall_catwalks() -> void:
	if not wall_catwalks_enabled:
		return
	for child in get_children():
		var block := child as Block
		if block == null or block.is_in_group("no_wall_catwalk"):
			continue
		if block.look == Block.Look.WALL or block.size.x < 40.0 or block.size.y > 100.0 or block.size.x < block.size.y:
			continue
		if String(block.name).begins_with("Wall") or String(block.name) == "Ceiling":
			continue
		if block.position.y + block.size.y >= float(bounds.end.y) - 30.0:
			continue
		if block.get_node_or_null("WallCatwalk") != null:
			continue
		var hardware := WALL_CATWALK.new()
		hardware.name = "WallCatwalk"
		hardware.extent = block.size
		block.add_child(hardware)


## Register a repeatable spell receiver at a visible world-space mechanism.
func add_spell_target(at: Vector2,action: Callable,condition: Callable = Callable(),marker: bool = false) -> MoonTarget:
	var target := MoonTarget.new()
	target.position = at
	target.action = action
	target.condition = condition
	target.show_marker = marker
	target.z_index = 1
	add_child(target)
	return target

func _lift_available(deck: MoonLift,top: bool) -> bool:
	return not is_solved and deck.powered and not deck.has_rider() and (deck.phase<0.01 if top else deck.phase>0.99)

func _call_remote_lift(deck: MoonLift,top: bool) -> void:
	deck.call("request_landing",top)

func add_lift_receivers(deck: MoonLift) -> void:
	# Two fixed landing crystals; they do not follow the moving elevator.
	for top in [false,true]:
		var y: float = deck.upper_y if top else deck.lower_y
		add_spell_target(Vector2(deck.position.x,y-66.0),_call_remote_lift.bind(deck,top),_lift_available.bind(deck,top),true)

func _clock_available(hand: ClockHand,right: bool) -> bool:
	return not is_solved and hand.running and not hand._moving and not hand.has_rider() and (hand.phase<0.01 if right else hand.phase>0.99)

func add_clock_receivers(hand: ClockHand) -> void:
	for right in [false,true]:
		add_spell_target(hand.point_at(1.0 if right else 0.0)+Vector2(0,-66),hand.request_bank.bind(right),_clock_available.bind(hand,right),true)

func try_boarded_spell() -> bool:
	if is_solved:
		return false
	for child in get_children():
		if child is EchoDial and child.try_cast():
			return true
		if child is MoonLift and child.has_method("request_landing") and child.powered and child.has_rider():
			if child.phase<0.01 or child.phase>0.99:
				child.call("request_landing",child.phase<0.5)
				return true
		elif child is ClockHand and child.running and child.has_rider() and not child._moving:
			child.request_bank(child.phase<0.5)
			return true
	return false

func _on_exit() -> void:
	if is_solved:
		return
	is_solved = true
	off_route = finishes_off_route()
	var player := get_node_or_null("Player") as Node2D
	if get_tree().current_scene==self:
		GameplayFeedback.play_over(get_tree(),"shortcut" if off_route else "success")
	elif player != null:
		GameplayFeedback.play_at(self,"success",player.global_position+Vector2(0,-45))
	solved.emit()


func _draw() -> void:
	# Painted fallback hall for rooms without their own painting. Rooms with a
	# full painting hide this via self_modulate, as before.
	var area := Rect2(bounds)
	PAINTED_SURFACES.hall(self, area, floor_levels(), backdrop_wall_tint, backdrop_glass_tint, backdrop_window_pattern)
	for pit in pits:
		PAINTED_SURFACES.pit(self, pit)


## Tops of the substantial walkable storeys (ascending); each gets a row of
## painted windows. Falls back to a single line 72% down the room.
func floor_levels() -> PackedFloat32Array:
	var widths := {}
	var lowest_top := {}
	var widest := 0.0
	for child in get_children():
		var block := child as Block
		if block == null or String(block.name).begins_with("Wall") or String(block.name) == "Ceiling":
			continue
		var key := roundi(block.position.y / 20.0)
		widths[key] = float(widths.get(key, 0.0)) + block.size.x
		lowest_top[key] = maxf(float(lowest_top.get(key, -INF)), block.position.y)
		widest = maxf(widest, float(widths[key]))
	var levels := PackedFloat32Array()
	for key: int in widths:
		if float(widths[key]) >= maxf(300.0, widest * 0.3):
			levels.append(float(lowest_top[key]))
	levels.sort()
	if levels.is_empty():
		levels.append(float(bounds.position.y) + float(bounds.size.y) * 0.72)
	return levels
