extends Node2D
## Optional collectible revealed only by the actual nearby lantern.
const SAVE_PATH := "user://clockwork_watches.cfg"
@export var watch_id := "lantern_bride"
@export var save_path := SAVE_PATH
@export var light_range := 145.0
var collected := false
var revealed := false
var _config := ConfigFile.new()

func _ready() -> void:
	_config.load(save_path)
	collected = bool(_config.get_value("watches", watch_id, false))
	visible = not collected

func update_watch(player: Player, lantern: Crate) -> void:
	if collected:
		return
	var lit := lantern.modulate.a > 0.95 and global_position.distance_to(lantern.global_position) <= light_range
	update_reveal(player, lit)

func update_reveal(player: Player, lit: bool) -> void:
	if collected:
		return
	if lit != revealed:
		revealed = lit
		queue_redraw()
	if revealed and global_position.distance_to(player.global_position + Vector2(0,-40)) < 45.0:
		collected = true
		GameplayFeedback.play_at(self,"collect",global_position)
		_config.load(save_path)
		_config.set_value("watches", watch_id, true)
		if _config.save(save_path) != OK:
			push_warning("Could not save pocket watch collection")
		hide()

func _draw() -> void:
	if not revealed or collected:
		return
	draw_circle(Vector2.ZERO, 19.0, Color(0.94,0.77,0.43,0.14))
	draw_circle(Vector2.ZERO, 9.0, Color("88714e"))
	draw_circle(Vector2.ZERO, 7.0, Color("dfcfb3"))
	draw_arc(Vector2(0,-11),3,0,TAU,16,Color("c8a772"),1.5,true)
	draw_line(Vector2.ZERO,Vector2(0,-5),Color("3a3038"),1.2,true)
	draw_line(Vector2.ZERO,Vector2(4,2),Color("3a3038"),1.2,true)
