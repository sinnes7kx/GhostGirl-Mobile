extends Node2D
## A secret action reveals the collectible for the entire attempt.
const LIGHT := preload("res://effects/interaction_light.gd")
const WATCH_ART := preload("res://art/trophies/stopwatch_gold.png")
const PICKUP_FX := preload("res://effects/watch_pickup.gd")
const PICKUP_REACH := 45.0
const SAVE_PATH := "user://clockwork_watches.cfg"
@export var watch_id := "lantern_bride"
@export var save_path := SAVE_PATH
@export var light_range := 145.0
@export var qualifies_for_trophy := true
@export var high_ledge_route := false
## Optional generic behavior for new rooms; existing authored puzzles retain their reveal rules.
@export var reveal_on_proximity := false
@export var reveal_distance := 110.0
## Size of the picture only. She picks it up within PICKUP_REACH however small it is drawn.
@export_range(0.3,3.0,0.05) var visual_size := 0.75
@export_range(0.5,5.0,0.1) var half_turn_seconds := 1.8
@export_range(0.0,12.0,0.5) var bob_height := 4.0
@export_range(1.0,8.0,0.1) var bob_period := 2.8
var _bob_clock := 0.0
var _bob_offset := Vector2.ZERO
var _turn_clock := 0.0
var _turn_angle := 0.0
var visited_this_run := false
var collected := false
var revealed := false
var _config := ConfigFile.new()

func _ready() -> void:
	_config.load(save_path)
	collected = bool(_config.get_value("watches", watch_id, false))
	visible = false
	z_index = 12
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	set_process(false)
	set_physics_process(high_ledge_route or reveal_on_proximity)

func _physics_process(_delta: float) -> void:
	var player := get_parent().get_node_or_null("Player") as Player
	if player != null:
		var high := player.is_on_floor() and absf(player.global_position.y-(global_position.y+40.0))<8.0
		update_reveal(player,high_ledge_route and high or reveal_on_proximity and global_position.distance_to(player.global_position+Vector2(0,-40))<=reveal_distance)

func update_watch(player: Player, lantern: Crate) -> void:
	var lit := lantern.modulate.a > 0.95 and global_position.distance_to(lantern.global_position) <= light_range
	update_reveal(player, lit)

func update_reveal(player: Player, lit: bool) -> void:
	if lit and not revealed:
		revealed = true
		show()
		set_process(true)
		queue_redraw()
		GameplayFeedback.play_at(self,"secret",global_position,1.0,false)
		var hud := get_parent().get_node_or_null("HUD")
		if hud != null and hud.has_method("show_secret_revealed"):
			hud.call_deferred("show_secret_revealed")
	if revealed and not visited_this_run and global_position.distance_to(player.global_position+Vector2(0,-40))<PICKUP_REACH:
		visited_this_run = true
		if qualifies_for_trophy and get_parent() is Room:
			(get_parent() as Room).qualify_route()
		# Revisiting a previously collected secret still earns route credit.
		if collected:
			_play_pickup()
			GameplayFeedback.play_at(self,"collect",global_position,0.65)
			set_process(false)
			hide()
	if collected:
		return
	if revealed and global_position.distance_to(player.global_position + Vector2(0,-40)) < PICKUP_REACH:
		collected = true
		_play_pickup()
		GameplayFeedback.play_at(self,"collect",global_position)
		var toast_hud := get_parent().get_node_or_null("HUD")
		if toast_hud != null and toast_hud.has_method("show_secret_watch"):
			toast_hud.call_deferred("show_secret_watch")
		_config.load(save_path)
		_config.set_value("watches", watch_id, true)
		if _config.save(save_path) != OK:
			push_warning("Could not save pocket watch collection")
		elif save_path == SAVE_PATH:
			Cosmetics.check_secret_watch_reward()
			var rewards := Cosmetics.check_secret_wing_rewards()
			rewards.append_array(Cosmetics.check_spore_rewards())
			var hud := get_parent().get_node_or_null("HUD")
			if hud!=null and hud.has_method("_show_achievement_reward"):
				for reward in rewards:
					hud.call_deferred("_show_achievement_reward",reward)
		set_process(false)
		hide()

func _process(delta: float) -> void:
	_turn_clock = fposmod(_turn_clock + delta, half_turn_seconds * 2.0)
	_turn_angle = PI * (0.5 - 0.5 * cos(PI * _turn_clock / half_turn_seconds))
	_bob_clock = fposmod(_bob_clock + delta, bob_period)
	_bob_offset.y = sin(TAU * _bob_clock / bob_period) * bob_height
	queue_redraw()

func _draw() -> void:
	if not revealed or visited_this_run:
		return
	LIGHT.halo(self,_bob_offset,Vector2(84,84) * visual_size,Color("eed09c"),0.46)
	for side in [-1.0,1.0]:
		LIGHT.diamond(self,_bob_offset + Vector2(15.0*side,-8) * visual_size,1.8 * visual_size,Color("ffe5b6",0.76))
	# Rotate only the illustration; the world position and pickup radius stay fixed.
	draw_set_transform(_bob_offset, _turn_angle, Vector2.ONE * visual_size)
	draw_texture_rect(WATCH_ART,Rect2(-16,-20,32,40),false)
	draw_set_transform(Vector2.ZERO)

func _play_pickup() -> void:
	var effect = PICKUP_FX.new()
	effect.position = position + _bob_offset
	effect.start_angle = _turn_angle
	effect.art_size = visual_size
	get_parent().add_child(effect)
