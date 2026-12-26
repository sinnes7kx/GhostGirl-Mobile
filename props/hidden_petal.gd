extends Node2D
## A little secret for whoever takes the high way round: one rose petal that never falls.
## From below there is only a glint now and then, and a petal drifting down from it.
signal found
const GLOW := preload("res://art/effects/moon_glow.tres")
const PAINTED := preload("res://art/painted_texture_source.gd")
const SAVE_PATH := "user://clockwork_watches.cfg"
const THREAD := 10
@export var petal_id := "weighed_door"
@export var save_path := SAVE_PATH
@export var reach := 58.0
@export var glint_every := 5.0
var collected := false            ## in an earlier visit, or this one
var _taken := false
var _clock := 0.0
var _petal: Texture2D

func _ready() -> void:
	var config := ConfigFile.new()
	config.load(save_path)
	collected = bool(config.get_value("petals", petal_id, false))
	_petal = PAINTED.particle("trail_rose_petals")
	z_index = 11

func _physics_process(_delta: float) -> void:
	var player := get_parent().get_node_or_null("Player") as Player
	if player != null and not _taken and not player._fading and global_position.distance_to(player.global_position + Vector2(0, -44)) < reach:
		take()

func take() -> void:
	_taken = true
	set_physics_process(false)
	GameplayFeedback.play_at(self, "collect", global_position, 1.0 if not collected else 0.6)
	found.emit()
	if collected:
		return
	collected = true
	var config := ConfigFile.new()
	config.load(save_path)
	config.set_value("petals", petal_id, true)
	if config.save(save_path) == OK and save_path == SAVE_PATH:
		Cosmetics.thread += THREAD
		Cosmetics.save_game()
	var hud := get_parent().get_node_or_null("HUD")
	if hud != null and hud.has_method("show_secret_petal"):
		hud.call_deferred("show_secret_petal", _petal)

func _process(delta: float) -> void:
	_clock += delta
	queue_redraw()

func _draw() -> void:
	if _taken or _petal == null:
		return
	var player := get_parent().get_node_or_null("Player") as Node2D
	var close := 0.0 if player == null else 1.0 - smoothstep(150.0, 380.0, global_position.distance_to(player.global_position))
	var glint := pow(maxf(0.0, sin(TAU * fposmod(_clock / glint_every, 1.0))), 14.0)
	var ink := Color(1, 1, 1, (0.30 if collected else 0.42) + 0.58 * close)
	var halo := Vector2.ONE * (26.0 + 34.0 * close + 26.0 * glint)
	draw_texture_rect(GLOW, Rect2(-halo * 0.5, halo), false, Color(1.0, 0.74, 0.84, 0.16 + 0.34 * close + 0.45 * glint))
	for i in 4:
		var way := Vector2.from_angle(float(i) * PI * 0.5) * (6.0 + 17.0 * glint)
		draw_line(way * 0.2, way, Color(1.0, 0.95, 0.92, glint * 0.9), 1.4, true)
	var dims := _petal.get_size()
	var extent := dims / maxf(dims.x, dims.y) * 21.0
	draw_set_transform(Vector2(0, sin(_clock * 1.7) * 3.0), 0.5 * sin(_clock * 0.9), Vector2(0.55 + 0.45 * cos(_clock * 1.3), 1.0))
	draw_texture_rect(_petal, Rect2(-extent * 0.5, extent), false, ink)
	# One of them lets go and drifts down now and then: the only thing seen from the floor.
	var fall := fposmod(_clock / (glint_every * 1.6), 1.0)
	if not collected and fall < 0.8:
		var u := fall / 0.8
		draw_set_transform(Vector2(sin(u * 11.0) * 24.0 - 30.0 * u, 230.0 * u), u * 9.0, Vector2(0.4 + 0.6 * absf(cos(u * 13.0)), 1.0))
		draw_texture_rect(_petal, Rect2(-extent * 0.3, extent * 0.6), false, Color(1, 1, 1, 0.65 * sin(u * PI)))
	draw_set_transform(Vector2.ZERO)
