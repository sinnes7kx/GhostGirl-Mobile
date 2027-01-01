extends Node2D
## Graphical regression fixture: real cosmetics and swept orb physics, isolated saves.
const Orb := preload("res://player/moon_orb_effect.gd")
var failures := 0
var capture_dir := ""
func _ready() -> void:
	_run.call_deferred()
func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ")+label)
	if not ok: failures += 1
func frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame
func capture(label: String) -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	if not capture_dir.is_empty():
		var pixels := get_viewport().get_texture().get_image()
		check(pixels.save_png(capture_dir.path_join(label+".png"))==OK,"capture "+label)
func shot(style: String, accepted: bool) -> void:
	var target := MoonTarget.new()
	target.position = Vector2(740,340)
	target.enabled = accepted
	add_child(target)
	var hits := [0]
	target.activated.connect(func() -> void: hits[0] += 1)
	var orb := Orb.new()
	orb.position = Vector2(350,340)
	orb.cosmetic_style = style
	orb.travel_range = 470.0
	add_child(orb)
	await frames(3)
	check(orb._painted_spell!=null,"installed painted spell "+style)
	await capture(style+"_launch_"+str(accepted))
	await frames(12)
	check(not orb._impact and orb._trail.size()>1,"real flight and trail "+style)
	await capture(style+"_flight_"+str(accepted))
	for i in 50:
		if orb._impact: break
		await frames(1)
	check(orb._impact and orb._accepted==accepted and hits[0]==int(accepted),"actual swept hit or miss "+style+" "+str(accepted))
	await frames(4)
	await capture(style+"_impact_"+str(accepted))
	await frames(44)
	check(not is_instance_valid(orb),"impact and trail expire "+style)
	target.queue_free()
	await frames(2)
func hook_skin(id: String) -> void:
	var cos := get_tree().root.get_node("Cosmetics")
	cos.owned.append({"id":id,"tier":1,"tint":0,"wear":0,"shimmer":false,"roll_seed":100+cos.owned.size()})
	cos.equip(cos.owned.size()-1)
	var floor_body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(1200,40)
	shape.shape = rect
	floor_body.position = Vector2(600,640)
	floor_body.add_child(shape)
	add_child(floor_body)
	var player := load("res://player/player.tscn").instantiate() as Player
	player.position = Vector2(300,620)
	add_child(player)
	player._cam.enabled = false
	var ring := HookRing.new()
	ring.position = Vector2(550,340)
	add_child(ring)
	await frames(12)
	check(player.is_on_floor() and player.candidate==ring,"normal hook target "+id)
	check(Cosmetics.hook_appearance().head==(Cosmetics.hook_texture_for(Cosmetics.worn_instance("hook")) if Cosmetics.cells(id)==Vector2i.ONE else Cosmetics.look_texture(id)),"actual equipped hook art "+id)
	check(player.fire_hook(),"actual hook windup "+id)
	await frames(13)
	check(player.hook_state==Player.Hook.FLYING,"hook in flight "+id)
	await capture(id+"_flight")
	for i in 45:
		if player.hook_state==Player.Hook.SWINGING: break
		await frames(1)
	check(player.hook_state==Player.Hook.SWINGING and player.hook_tip.distance_to(ring.global_position)<2.0,"hook latches at true target "+id)
	await capture(id+"_latch")
	player.release_hook(true)
	await frames(22)
	check(is_zero_approx(player._hook_impact_left),"hook impact fades "+id)
	player.queue_free()
	ring.queue_free()
	floor_body.queue_free()
	await frames(2)
func _run() -> void:
	capture_dir = OS.get_environment("GHOST_GIRL_CAPTURE_DIR")
	if not capture_dir.is_empty(): DirAccess.make_dir_recursive_absolute(capture_dir)
	var backdrop := ColorRect.new()
	backdrop.color = Color("302638")
	backdrop.size = Vector2(1280,720)
	backdrop.z_index = -10
	add_child(backdrop)
	# Near-expired samples reproduce the smallest possible render geometry.
	var orb := Orb.new()
	orb.position = Vector2(640,360)
	add_child(orb)
	orb.set_physics_process(false)
	orb._launch_set = true
	orb._visual_age = 1.0
	orb._impact = true
	orb._impact_age = 0.3
	orb._trail.assign([Vector2(600,360),Vector2(613.333,360),Vector2(626.667,360),Vector2(640,360)])
	orb._trail_age.assign([orb.trail_seconds-0.0000000000000001,orb.trail_seconds-0.0000000000000001,orb.trail_seconds-0.0000000000000001,0.0])
	orb.queue_redraw()
	await capture("near_expiry_trail")
	check(orb._trail.size()==4,"near-expiry trail samples rendered")
	orb.queue_free()
	await frames(2)
	for style in ["glow_rose_spark","glow_pale_wisp"]:
		await shot(style,true)
		await shot(style,false)
	var cos := get_tree().root.get_node("Cosmetics")
	cos.save_path = "user://cosmetic_motion_render_fixture.json"
	cos.reset()
	var owned := {"id":"wings_pale_moth","tier":1,"tint":0,"wear":0,"shimmer":false,"roll_seed":42}
	cos.owned.append(owned)
	cos.equip(0)
	cos.equip(1)
	cos.load_game()
	check(cos.owned.size()==1 and int(cos.equipped.get("wings",-1))==0,"only owned item equipped and persisted")
	var mirror = load("res://ui/wardrobe_mirror.tscn").instantiate()
	mirror.position = Vector2(440,100)
	mirror.size = Vector2(400,480)
	add_child(mirror)
	var saved: Dictionary = cos.equipped_look()
	for wing in ["wings_pale_moth","wings_nocturne"]:
		var look: Dictionary = {"wings":{"id":wing,"tint":0},"trail":{"id":"trail_rose_petals" if wing=="wings_pale_moth" else "trail_moon_dust","tint":0},"hook":{"id":"hook_silver_thorn" if wing=="wings_pale_moth" else "hook_moonclasp","tint":0},"spell_glow":{"id":"glow_rose_spark" if wing=="wings_pale_moth" else "glow_pale_wisp","tint":0}}
		mirror.set_look(look)
		await frames(45)
		var fx: Node2D = mirror.accessories
		check(fx._wing_mesh.visible and fx._wing_mesh.texture==fx.wings,"painted wings "+wing)
		check(fx._wing_mesh.position.distance_to(fx._anchor("back",fx.wing_offset,Vector2.ZERO).origin)<0.8,"wing root follows body "+wing)
		check(fx._trail_points.size()>0 and fx._trail_points.size()<=fx.MAX_TRAIL,"bounded painted trail "+wing)
		check(cos.equipped_look()==saved and cos.owned.size()==1,"preview does not mutate ownership "+wing)
		await capture(wing+"_preview")
	mirror.set_look(saved)
	await frames(3)
	check(mirror.look==saved and mirror.accessories._trail_points.is_empty(),"cancel restores equipped look and clears preview particles")
	await capture("preview_restored")
	mirror.queue_free()
	await frames(2)
	for id in ["hook_silver_thorn","hook_moonclasp"]:
		await hook_skin(id)
	print("RESULT %d failures" % failures)
	await preload("res://tests/test_shutdown.gd").finish(self,failures)
