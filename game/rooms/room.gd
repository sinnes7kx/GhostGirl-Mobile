class_name Room
extends Node2D
## A puzzle room: draws the moonlit hall behind its children and reports when it is solved.

signal solved
const BACKDROP_FIT := preload("res://effects/backdrop_fit.gd")

@export var room_name := "The Weighed Door"
@export var bounds := Rect2i(0, 0, 1600, 720)
@export var pits: Array[Rect2] = []  ## drawn as dark spike pits
@export var camera_bounds := Rect2i()
@export_range(0.75, 2.0) var camera_zoom := 1.0
var is_solved := false
## Reset on every scene attempt; previous collections cannot qualify a run.
var route_qualified := false

func qualify_route() -> void:
	route_qualified = true

func watch_count() -> String:
	var watch := get_node_or_null("HiddenWatch")
	if watch == null:
		return ""
	return "1/1" if bool(watch.get("collected")) else "0/1"


func _ready() -> void:
	# Keep authored world-space painting rectangles and collision coordinates.
	# Lantern Bride has an exact-ratio, intentionally aligned cover painting.
	for child in get_children():
		if child is TextureRect and String(child.name).ends_with("Painting"):
			var painting := child as TextureRect
			var exact_cover := painting.stretch_mode==TextureRect.STRETCH_KEEP_ASPECT_COVERED and painting.texture!=null and absf(painting.size.aspect()-Vector2(painting.texture.get_size()).aspect())<0.002
			BACKDROP_FIT.attach(painting,exact_cover)
	var player := get_node_or_null("Player") as Player
	if player:
		player.set_camera_limits(camera_bounds if camera_bounds.has_area() else bounds, camera_zoom)
	var exit := get_node_or_null("Exit") as Zone
	if exit:
		exit.player_entered.connect(_on_exit)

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
	var player := get_node_or_null("Player") as Node2D
	if player != null:
		GameplayFeedback.play_at(self,"success",player.global_position+Vector2(0,-45))
	solved.emit()


func _draw() -> void:
	var w := float(bounds.size.x)
	var h := float(bounds.size.y)
	# Respect non-zero and negative room origins, including the daily crown.
	draw_set_transform(Vector2(bounds.position))
	# Sky gradient as horizontal bands (cheap on mobile, no texture).
	for i in 24:
		var t := float(i) / 23.0
		draw_rect(Rect2(-400, (h + 400.0) * t - 401.0, w + 800, (h + 400.0) / 23.0 + 2), Color("2d2640").lerp(Color("110d16"), t))
	# Moon with a soft halo.
	for r in [120.0, 90.0, 70.0]:
		draw_circle(Vector2(w * 0.78, 120), r, Color(0.85, 0.8, 0.95, 0.05))
	draw_circle(Vector2(w * 0.78, 120), 46, Color("e9e4f7"))
	# Far gothic skyline.
	var sky := PackedVector2Array([Vector2(-400, 470)])
	var x := -400.0
	var spires := [60.0, 140.0, 40.0, 190.0, 80.0, 120.0, 30.0, 170.0, 60.0, 110.0]
	var i := 0
	while x < w + 400.0:
		var sh: float = spires[i % spires.size()]
		sky.append_array([Vector2(x, 470), Vector2(x + 30, 470 - sh * 0.6), Vector2(x + 45, 470 - sh), Vector2(x + 60, 470 - sh * 0.6), Vector2(x + 90, 470)])
		x += 160.0
		i += 1
	sky.append_array([Vector2(w + 400, 470), Vector2(w + 400, h), Vector2(-400, h)])
	draw_colored_polygon(sky, Color("1a1521"))
	# Hall arches.
	for ax in range(80, int(w), 320):
		draw_arc(Vector2(ax + 60, 520), 60, PI, TAU, 24, Color("3b3346"), 12.0)
		draw_line(Vector2(ax, 520), Vector2(ax, 620), Color("3b3346"), 12.0)
		draw_line(Vector2(ax + 120, 520), Vector2(ax + 120, 620), Color("3b3346"), 12.0)
	draw_set_transform(Vector2.ZERO)
	for pit in pits:
		draw_rect(pit, Color("07050a"))
		var sx := pit.position.x
		while sx < pit.end.x - 1.0:
			draw_colored_polygon(PackedVector2Array([Vector2(sx, pit.end.y), Vector2(sx + 15, pit.end.y - 34), Vector2(sx + 30, pit.end.y)]), Color("2a2030"))
			sx += 30.0
