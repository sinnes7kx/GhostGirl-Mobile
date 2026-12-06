extends Node
const Wardrobe = preload("res://autoload/cosmetics.gd")
var failures := 0
func _ready() -> void:
	_run.call_deferred()
func check(ok: bool,label: String) -> void:
	print(("PASS " if ok else "FAIL ")+label)
	if not ok:
		failures += 1
func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
func _run() -> void:
	var watches_path := "user://test_secret_watches.cfg"
	var wardrobe_path := "user://test_secret_wardrobe.json"
	var wardrobe := Wardrobe.new()
	wardrobe.save_path = wardrobe_path
	DirAccess.remove_absolute(ProjectSettings.globalize_path(watches_path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(wardrobe_path))
	check(not wardrobe.check_secret_watch_reward(watches_path),"no reward without collected watches")
	var watches := ConfigFile.new()
	for i in Wardrobe.SECRET_WATCH_IDS.size()-1:
		watches.set_value("watches",Wardrobe.SECRET_WATCH_IDS[i],true)
	watches.set_value("watches","unrelated_daily",true)
	watches.save(watches_path)
	check(not wardrobe.check_secret_watch_reward(watches_path) and wardrobe.owned.is_empty(),"unrelated watches cannot replace a missing campaign watch")
	watches.set_value("watches",Wardrobe.SECRET_WATCH_IDS.back(),true)
	watches.save(watches_path)
	check(wardrobe.check_secret_watch_reward(watches_path) and wardrobe.owned.size()==1,"all twelve hidden watches grant exclusive hook")
	check(not wardrobe.check_secret_watch_reward(watches_path) and wardrobe.owned.size()==1,"collection reward is idempotent")
	var random_pool := wardrobe.items_of_tier(Wardrobe.Tier.ETERNAL)
	check(not random_pool.has(wardrobe.item(Wardrobe.SECRET_HOOK)),"secret skin excluded from random rolls")
	wardrobe.thread = 9999
	check(not wardrobe.craft(Wardrobe.SECRET_HOOK,0),"secret skin cannot be crafted")
	wardrobe.equip(0)
	var look := wardrobe.hook_appearance()
	check(look.head!=null and look.head!=wardrobe._hook_head(0) and look.chain==Color("e5c692"),"exclusive moonstone and gold hook appearance")
	wardrobe.load_game()
	check(wardrobe.has_seen(Wardrobe.SECRET_HOOK) and wardrobe.equipped.get("hook",-1)==0,"skin and equipped selection persist")
	wardrobe.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(watches_path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(wardrobe_path))
	# Actual Area2D body_entered, not a direct respawn call: reproduces the
	# physics-flush crash path while carrying a crate.
	var room := load("res://rooms/weighed_door.tscn").instantiate() as Room
	add_child(room)
	var player := room.get_node("Player") as Player
	var cargo := room.get_node("Crate") as Crate
	await frames(20)
	player.carried = cargo
	cargo.set_carried(true)
	check(cargo.freeze and player.carried==cargo,"fixture holds real rigid body")
	player.global_position = Vector2(850,790)
	player.velocity = Vector2.ZERO
	await frames(70)
	check(player.carried==null and not cargo.freeze and cargo.collision_layer==4,"actual pit trigger safely releases carried crate")
	check(player.global_position.distance_to(player.spawn_point)<20.0 and cargo.global_position.distance_to(cargo._home)<110.0,"player and crate return safely")
	print("RESULT %d failures" % failures)
	await preload("res://tests/test_shutdown.gd").finish(self,failures)
