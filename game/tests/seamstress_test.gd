extends SceneTree
var failures := 0
func _initialize() -> void:
	_run.call_deferred()
func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ")+label)
	if not ok: failures += 1
func _run() -> void:
	var cos := root.get_node("Cosmetics")
	var store := root.get_node("Store")
	var hub: Control = load("res://rooms/seamstress.tscn").instantiate()
	root.add_child(hub)
	await process_frame
	var before: int = cos.owned.size()
	var equipped: Dictionary = cos.equipped.duplicate(true)
	var dress: Dictionary = cos.item("dress_moth_wing")
	var hook: Dictionary = cos.item("hook_bleeding_heart")
	hub._open_shop(true)
	check(hub._cards.get_child_count() == store.products().size()+1,"catalog SKU cards and restore control")
	hub._try_on(dress)
	check(hub._preview_id == dress.id and hub._preview_color == Color.WHITE.lerp(Color(str(dress.tints[0][1])),0.55),"temporary dress preview")
	check(cos.owned.size() == before and cos.equipped == equipped,"preview does not grant or equip")
	hub._try_on(hook)
	check(hub._preview_id == hook.id and hub._preview_color == cos.dress_color(),"hook preview does not recolor character")
	hub._close_shop()
	check(hub._preview_id.is_empty() and not hub._shop.visible,"closing restores current look")
	hub._open_shop(false)
	check(hub._cards.get_child_count() == maxi(before,1),"wardrobe lists owned items only")
	check(not store.is_available(),"unconnected billing stays unavailable")
	hub._close_shop()
	check(cos.owned.size() == before and cos.equipped == equipped,"hub creates no rewards or purchases")
	print("RESULT %d failures" % failures)
	quit(failures)
