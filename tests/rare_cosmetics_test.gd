extends "res://tests/cosmetic_motion_render_test.gd"
## Rare cosmetics: prismatic colours that flow, a chain and a strike of its own for every Eternal hook, and a
## light that suits the other Moonlit and Eternal pieces. Run it in a window; the pictures are measured.
## GHOST_GIRL_PART=looks, hooks or stage runs one third of it.
const DRIFTING := preload("res://effects/drifting_piece.gd")
const ETERNAL_HOOKS := ["hook_keeper_of_hours","hook_dark_matter","hook_soul_reaper","hook_rose_scythe"]
const PRISMATIC := ["hook_prism_aurora","glow_prism_swirl","companion_prism_butterfly","horns_prism","trail_prism_stardust"]
const LIVELY := ["hook_keeper_of_hours","hook_dark_matter","hook_soul_reaper","hook_rose_scythe","hook_rose_gold_laureate","hook_reaper_crescent",
	"glow_orrery","glow_void_rose","companion_clockwork_owl","companion_vesper_moth","companion_little_reaper","trail_ember_spores","trail_golden_hours"]
var cos: Node

func _run() -> void:
	capture_dir = OS.get_environment("GHOST_GIRL_CAPTURE_DIR")
	if not capture_dir.is_empty(): DirAccess.make_dir_recursive_absolute(capture_dir)
	cos = get_tree().root.get_node("Cosmetics")
	var part := OS.get_environment("GHOST_GIRL_PART")
	cos.save_path = "user://rare_cosmetics_%s_fixture.json" % part
	cos.reset()
	var backdrop := ColorRect.new()
	backdrop.color = Color("302638")
	backdrop.size = Vector2(1280,720)
	backdrop.z_index = -10
	add_child(backdrop)
	rules()
	if part in ["","looks"]: await moving_light()
	if part in ["","hooks"]:
		for id: String in ETERNAL_HOOKS: await bite(id)
		await bite("hook_silver_thorn")
		alike()
	if part in ["","stage"]: await wardrobe()
	print("RESULT %d failures" % failures)
	await preload("res://tests/test_shutdown.gd").finish(self,failures)

func rules() -> void:
	for entry: Dictionary in cos.CATALOG:
		var id := str(entry.id)
		var prism: bool = "prism" in id and entry.slot!="shoes"   # the stockings have their rainbow painted on
		check(prism==(cos.drift(id)>0.0),"prismatic pieces and only they shift colour "+id)
		if entry.has("living"):
			check(entry.tier>=cos.Tier.MOONLIT and cos.LIVING.has(entry.living),"only rare pieces have living light "+id)
			check(is_equal_approx(cos.shine(id).liveliness,1.0 if entry.tier==cos.Tier.ETERNAL else 0.6),"as strong as its tier "+id)
		var eternal: bool = entry.slot=="hook" and entry.tier==cos.Tier.ETERNAL
		check(eternal==entry.has("chain") and eternal==entry.has("strike"),"own chain and strike for Eternal hooks only "+id)
	for id: String in PRISMATIC+LIVELY:
		check(not cos.shine(id).is_empty() and is_same(cos.shine(id),cos.shine(id)),"its light is made once "+id)
	var one := {"id":"hook_soul_reaper","tier":4,"tint":0,"wear":0,"shimmer":false,"chain_variant":2}
	check("Chrome violet" in cos.describe(one),"its chain is named")
	cos.owned.append(one.merged({"chain_variant":0},true))
	check(cos._owns_same_look(one),"the silver chain rolled with it makes no second look")
	cos.reset()

func shot_of(area: Rect2i) -> Image:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	return get_viewport().get_texture().get_image().get_region(area)

## How far two pictures are apart in hue and in light, over their painted part.
static func apart(a: Image, b: Image, ground: Color) -> Vector2:
	var hue := 0.0
	var light := 0.0
	var count := 0
	for y in range(0,a.get_height(),3):
		for x in range(0,a.get_width(),3):
			var p := a.get_pixel(x,y)
			var q := b.get_pixel(x,y)
			if absf(p.r-ground.r)+absf(p.g-ground.g)+absf(p.b-ground.b)<0.25: continue
			count += 1
			hue += Vector3(p.r-p.g,p.g-p.b,p.b-p.r).distance_to(Vector3(q.r-q.g,q.g-q.b,q.b-q.r))
			light += absf(p.get_luminance()-q.get_luminance())
	return Vector2(hue,light)/maxf(1.0,count)

func moving_light() -> void:
	var ids := PRISMATIC+LIVELY
	var pieces: Array[TextureRect] = []
	for i in ids.size():
		var plain := TextureRect.new()
		plain.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		plain.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		plain.size = Vector2(200,200)
		plain.position = Vector2(20+i%6*210,20+i/6*225)
		plain.texture = cos.single_texture(ids[i])
		plain.material = DRIFTING.lit(cos.shine(ids[i]))
		add_child(plain)
		pieces.append(plain)
	await frames(5)
	var before: Array[Image] = []
	var most: Array[Vector2] = []   # a hand of light rests between its ticks, so the largest of three counts
	for turn in 4:
		for i in ids.size():
			var now := await shot_of(Rect2i(pieces[i].position,pieces[i].size))
			if turn==0:
				before.append(now)
				most.append(Vector2.ZERO)
			else:
				var far := apart(before[i],now,Color("302638"))
				most[i] = most[i].max(far)
				if turn<3: continue
				far = most[i]
				print("     %s hue %.3f light %.3f" % [ids[i],far.x,far.y])
				if ids[i] in PRISMATIC:
					check(far.x>0.10,"its colours have moved on "+ids[i])
					check(far.y<0.13,"and its drawing can still be read "+ids[i])
				else:
					check(far.x+far.y>0.006,"its light moves "+ids[i])
			if turn==0 and ids[i] in ["glow_prism_swirl","hook_prism_aurora"]:
				# Not one tint over the whole piece: its halves are not turned the same way.
				var still: Material = pieces[i].material
				pieces[i].material = null
				var paint := await shot_of(Rect2i(pieces[i].position,pieces[i].size))
				pieces[i].material = still
				var half := Vector2i(100,200)
				var left := apart(paint.get_region(Rect2i(Vector2i.ZERO,half)),now.get_region(Rect2i(Vector2i.ZERO,half)),Color("302638"))
				var right := apart(paint.get_region(Rect2i(Vector2i(100,0),half)),now.get_region(Rect2i(Vector2i(100,0),half)),Color("302638"))
				check(absf(left.x-right.x)>0.005,"different colours on different sides "+ids[i])
		await capture("light_%d" % turn)
		await frames(50)
	for piece in pieces: piece.queue_free()
	await frames(2)

## Thrown for real: the chain at her hand, the strike where it lands, and both gone afterwards.
var strikes := {}
var chains := {}
func bite(id: String) -> void:
	var eternal := id in ETERNAL_HOOKS
	cos.owned.append({"id":id,"tier":4,"tint":0,"wear":0,"shimmer":false,"roll_seed":cos.owned.size()})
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
	ring.position = Vector2(480,430)
	add_child(ring)
	get_viewport().canvas_transform = Transform2D(0.0,Vector2.ONE*2.0,0.0,Vector2(-160,-600))
	await frames(12)
	check(player.fire_hook(),"throws "+id)
	for i in 60:
		if player.hook_state==Player.Hook.FLYING: break
		await frames(1)
	await frames(3)
	await capture(id+"_flight")
	for i in 45:
		if player.hook_state==Player.Hook.SWINGING: break
		await frames(1)
	check(player.hook_state==Player.Hook.SWINGING,"it lands "+id)
	var hit := player.get_node_or_null("EternalStrike")
	check((hit!=null)==eternal,"a strike of its own for Eternal hooks, sparks for the others "+id)
	check((player._own_chain!=null and player._own_chain.visible)==eternal,"its own chain, or the silver one "+id)
	if eternal:
		check(hit.position.distance_to(ring.global_position)<2.5 and hit.style==cos.item(id).strike.style,"it opens where the hook bites "+id)
		var reach: float = player._own_chain.points[0].distance_to(player.to_local(player.hand_position()))
		# Her painted hand is raised above the fixed point that the chain is measured from.
		check(reach<90.0 and player._own_chain.points[player._own_chain.count].distance_to(player.to_local(player.hook_tip))<2.5,"it runs from her hand to the hook "+id)
		check(player._own_chain.points.size()==player._own_chain.MAX_LINKS+1,"the chain keeps one array "+id)
		chains[id] = player._own_chain.material.get_shader_parameter("metal")
	for i in 7:
		await capture("%s_strike_%d" % [id,i])
		await frames(6)
	if eternal:
		strikes[id] = cos.item(id).strike.style
	await frames(20)
	check(player.get_node_or_null("EternalStrike")==null,"the strike is soon over "+id)
	player.release_hook(true)
	await frames(3)
	check(player._own_chain==null or not player._own_chain.visible,"the chain goes with the hook "+id)
	player.queue_free()
	ring.queue_free()
	floor_body.queue_free()
	await frames(2)
	get_viewport().canvas_transform = Transform2D.IDENTITY

func alike() -> void:
	for shown: Dictionary in [strikes,chains]:
		var different := {}
		for value: Variant in shown.values(): different[value] = true
		check(shown.size()==ETERNAL_HOOKS.size() and different.size()==shown.size(),"every Eternal hook has its own strike and chain")
	var chrome: Color = chains["hook_soul_reaper"]
	check(chrome.h>0.68 and chrome.h<0.80 and chrome.s>0.6,"the reaper's is violet")

func wardrobe() -> void:
	var looks := [["hook_keeper_of_hours","glow_orrery","companion_clockwork_owl","","trail_golden_hours"],
		["hook_dark_matter","glow_void_rose","companion_vesper_moth","","trail_ember_spores"],
		["hook_soul_reaper","","companion_little_reaper","",""],["hook_rose_scythe","","","",""],
		["hook_prism_aurora","glow_prism_swirl","companion_prism_butterfly","horns_prism","trail_prism_stardust"],
		["hook_reaper_crescent","","","",""],["hook_rose_gold_laureate","","","",""]]
	var mirror: Control = load("res://ui/wardrobe_mirror.tscn").instantiate()
	mirror.position = Vector2(20,10)
	mirror.size = Vector2(600,700)
	add_child(mirror)
	var stage: Control = load("res://ui/wardrobe_stage_3d.tscn").instantiate()
	stage.position = Vector2(640,10)
	stage.size = Vector2(620,700)
	add_child(stage)
	await frames(4)
	stage.finish_loading()
	stage.touched = true
	for i in looks.size():
		var look := {}
		for id: String in looks[i]:
			if not id.is_empty(): look[cos.item(id).slot] = {"id":id,"tint":0}
		mirror.set_look(look)
		stage.set_look(look)
		var id: String = looks[i][0]
		var eternal := id in ETERNAL_HOOKS
		check((mirror.get_node_or_null("EternalStrike")!=null)==eternal and (stage.get_node_or_null("EternalStrike")!=null)==eternal,"both views show once how it bites "+id)
		check((stage.pieces.hook.get_node_or_null("OwnChain")!=null)==eternal,"its chain in the 3D view "+id)
		await frames(16)
		check(mirror.own_chain.visible==eternal,"its chain in the mirror "+id)
		check(not mirror._pieces.has("hook"),"no second, small hook beside her "+id)
		check(mirror.held_hook.material.get_shader_parameter("living")==cos.shine(id).living,"its light in her hand "+id)
		await capture("wardrobe_%d_strike" % i)
		await frames(60)
		check(mirror.get_node_or_null("EternalStrike")==null,"and only once "+id)
		await capture("wardrobe_%d" % i)
		if look.has("trail") and id!="hook_dark_matter":
			check(mirror.accessories._pieces.size()==6 and stage.pieces.trail.mesh.material.particles_anim_h_frames==6,"its trail keeps its six pieces "+id)
	mirror.queue_free()
	stage.queue_free()
	await frames(2)
