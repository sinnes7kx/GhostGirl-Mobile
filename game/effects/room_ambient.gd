extends Node2D
## Bounded, deterministic, camera-correct atmosphere. No physics, input,
## collision, changes to puzzles, or per-particle scene nodes.
const PROFILES := {
	"moon_dust": {"color":Color("d4c3f6"),"velocity":Vector2(7,-9),"count":48,"size":1.8,"alpha":0.23,"kind":"dust"},
	"chapel_embers": {"color":Color("f1c48f"),"velocity":Vector2(4,-13),"count":32,"size":1.7,"alpha":0.21,"kind":"ember"},
	"sacristy_dust": {"color":Color("cab7cb"),"velocity":Vector2(9,-4),"count":48,"size":1.6,"alpha":0.22,"kind":"dust"},
	"clockwork": {"color":Color("d5ad75"),"velocity":Vector2(10,-11),"count":36,"size":1.4,"alpha":0.27,"kind":"spark"},
	"conservatory": {"color":Color("d1bdec"),"velocity":Vector2(12,-5),"count":65,"size":2.5,"alpha":0.32,"kind":"pollen"},
	"tower_wind": {"color":Color("b8c5e0"),"velocity":Vector2(34,8),"count":48,"size":1.6,"alpha":0.22,"kind":"wind"},
	"archive_dust": {"color":Color("c9b49b"),"velocity":Vector2(5,12),"count":48,"size":1.7,"alpha":0.22,"kind":"dust"},
	"shaft_drift": {"color":Color("a7c3d6"),"velocity":Vector2(-15,-22),"count":52,"size":1.6,"alpha":0.24,"kind":"wind"},
	"mirror_glints": {"color":Color("d0dcff"),"velocity":Vector2(4,-6),"count":60,"size":1.8,"alpha":0.32,"kind":"glint"},
	"moon_threads": {"color":Color("cdb7fa"),"velocity":Vector2(13,-8),"count":50,"size":2.1,"alpha":0.30,"kind":"wisp"},
	"cathedral": {"color":Color("f2deb4"),"velocity":Vector2(5,-8),"count":48,"size":1.6,"alpha":0.24,"kind":"dust"},
	"reliquary": {"color":Color("e5bfa2"),"velocity":Vector2(5,-8),"count":24,"size":1.5,"alpha":0.18,"kind":"ember"},
}
const GLOW := preload("res://art/effects/moon_glow.tres")
var profile := ""
var region := Rect2()
var _style: Dictionary = {}
var _samples: Array[Vector4] = []
var _clock := 0.0
var _layer: CanvasLayer

func configure(key: String, world_bounds: Rect2, owner_layer: CanvasLayer) -> void:
	profile = key
	region = world_bounds
	_layer = owner_layer
	_style = PROFILES.get(key,{})
	_samples.clear()
	if _style.is_empty() or not region.has_area():
		set_process(false)
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = absi(hash(key))+8417
	# Large chambers have more world coverage, but the cap stays mobile-friendly.
	var count := clampi(roundi(float(_style.count)*sqrt(region.get_area()/(1600.0*820.0))),12,180)
	for i in count:
		_samples.append(Vector4(rng.randf(),rng.randf(),rng.randf_range(0.65,1.35),rng.randf_range(0.0,TAU)))
	_layer.visibility_changed.connect(_sync_visibility)
	_sync_visibility()

func _sync_visibility() -> void:
	set_process(is_instance_valid(_layer) and _layer.visible and not _samples.is_empty())
	queue_redraw()

func _process(delta: float) -> void:
	_clock += minf(delta,0.1)
	queue_redraw()

func _draw() -> void:
	if _style.is_empty() or not is_instance_valid(_layer) or not _layer.visible:
		return
	var view := get_viewport()
	var transform_to_screen := view.get_canvas_transform()
	var visible_rect := view.get_visible_rect().grow(28.0)
	var zoom_factor := transform_to_screen.x.length()
	var velocity: Vector2 = _style.velocity
	var tint: Color = _style.color
	var kind: String = _style.kind
	for sample in _samples:
		var px := fposmod(sample.x*region.size.x+_clock*velocity.x*sample.z+sin(_clock*0.40+sample.w)*16.0,region.size.x)
		var py := fposmod(sample.y*region.size.y+_clock*velocity.y*sample.z+cos(_clock*0.32+sample.w)*8.0,region.size.y)
		var screen_at := transform_to_screen*(region.position+Vector2(px,py))
		if not visible_rect.has_point(screen_at):
			continue
		var twinkle := 0.58+0.42*sin(_clock*(0.55+sample.z*0.35)+sample.w)
		# Fade at wrap boundaries; particles no longer pop between opposite walls.
		var border := minf(minf(px,region.size.x-px),minf(py,region.size.y-py))
		var edge_fade := smoothstep(0.0,42.0,border)
		var alpha := float(_style.alpha)*twinkle*edge_fade
		var radius := clampf(float(_style.size)*sample.z*zoom_factor,0.65,4.0)
		var ink := Color(tint,alpha)
		if kind=="wind" or kind=="spark":
			var tail := velocity.normalized()*radius*(3.4 if kind=="wind" else 2.2)
			draw_line(screen_at-tail,screen_at,Color(tint,alpha*0.65),maxf(0.7,radius*0.62),true)
		elif kind=="wisp" or kind=="pollen" or kind=="ember":
			var extent := Vector2.ONE*radius*(8.0 if kind=="wisp" else 6.0)
			draw_texture_rect(GLOW,Rect2(screen_at-extent*0.5,extent),false,Color(tint,alpha*0.62))
			if kind=="pollen" and sample.z>1.13:
				# Large pollen gently flutters through the conservatory light.
				var axis := Vector2.from_angle(_clock*0.72+sample.w)
				draw_line(screen_at-axis*radius*1.6,screen_at+axis*radius*1.6,Color(tint,alpha*0.55),1.0,true)
		elif kind=="glint" and twinkle>0.82:
			draw_line(screen_at-Vector2(radius*2.6,0),screen_at+Vector2(radius*2.6,0),Color(tint,alpha*0.55),1.0,true)
			draw_line(screen_at-Vector2(0,radius*2.6),screen_at+Vector2(0,radius*2.6),Color(tint,alpha*0.55),1.0,true)
		draw_circle(screen_at,radius*(0.70 if kind=="wisp" else 1.0),ink,true,-1.0,true)
