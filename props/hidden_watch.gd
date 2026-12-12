extends Node2D
## A secret action reveals the collectible for the entire attempt.
const LIGHT := preload("res://effects/interaction_light.gd")
const SAVE_PATH := "user://clockwork_watches.cfg"
@export var watch_id := "lantern_bride"
@export var save_path := SAVE_PATH
@export var light_range := 145.0
@export var qualifies_for_trophy := true
@export var high_ledge_route := false
## Optional generic behavior for new rooms; existing authored puzzles retain their reveal rules.
@export var reveal_on_proximity := false
@export var reveal_distance := 110.0
var visited_this_run := false
var collected := false
var revealed := false
var _config := ConfigFile.new()

func _ready() -> void:
	_config.load(save_path)
	collected = bool(_config.get_value("watches", watch_id, false))
	visible = not collected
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
		queue_redraw()
		var hud := get_parent().get_node_or_null("HUD")
		if hud != null and hud.has_method("show_secret_revealed"):
			hud.call_deferred("show_secret_revealed")
	if revealed and not visited_this_run and global_position.distance_to(player.global_position+Vector2(0,-40))<45.0:
		visited_this_run = true
		if qualifies_for_trophy and get_parent() is Room:
			(get_parent() as Room).qualify_route()
		# Revisiting a previously collected secret still earns route credit.
		if collected:
			GameplayFeedback.play_at(self,"collect",global_position,0.65)
	if collected:
		return
	if revealed and global_position.distance_to(player.global_position + Vector2(0,-40)) < 45.0:
		collected = true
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
			var hud := get_parent().get_node_or_null("HUD")
			if hud!=null and hud.has_method("_show_achievement_reward"):
				for reward in rewards:
					hud.call_deferred("_show_achievement_reward",reward)
		hide()

func _draw() -> void:
	if not revealed or collected:
		return
	LIGHT.halo(self,Vector2.ZERO,Vector2(63,63),Color("eed09c"),0.46)
	for side in [-1.0,1.0]:
		LIGHT.diamond(self,Vector2(15.0*side,-8),1.8,Color("ffe5b6",0.76))
	draw_circle(Vector2.ZERO, 9.0, Color("88714e"))
	draw_circle(Vector2.ZERO, 7.0, Color("dfcfb3"))
	draw_arc(Vector2(0,-11),3,0,TAU,16,Color("c8a772"),1.5,true)
	draw_line(Vector2.ZERO,Vector2(0,-5),Color("3a3038"),1.2,true)
	draw_line(Vector2.ZERO,Vector2(4,2),Color("3a3038"),1.2,true)
