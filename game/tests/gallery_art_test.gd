extends Node
var failures := 0
func _ready() -> void:
	_run.call_deferred()
func check(ok: bool,label: String) -> void:
	print(("PASS " if ok else "FAIL ")+label)
	if not ok:
		failures += 1
func _run() -> void:
	var conservatory := load("res://rooms/moon_lock.tscn").instantiate() as Room
	add_child(conservatory)
	await get_tree().process_frame
	var painting := conservatory.get_node("ConservatoryPainting") as TextureRect
	check(painting.texture!=null and painting.stretch_mode==TextureRect.STRETCH_KEEP_ASPECT_COVERED,"conservatory never stretches its painting")
	if ResourceLoader.exists("res://art/clockwork_nave/moon_lock_repaint.webp"):
		check(painting.texture.resource_path.ends_with("moon_lock_repaint.webp"),"new original painting takes priority")
	var floor_node := conservatory.get_node("UpperGallery") as Block
	var skin := floor_node.get_node("GallerySkin") as GallerySkin
	var deck := skin.get_node("Deck") as Sprite2D
	check(deck.texture!=null and is_equal_approx(deck.scale.x,deck.scale.y),"stone deck uses uniform scale")
	check(is_equal_approx(deck.region_rect.size.x*deck.scale.x,floor_node.size.x),"partial tiles crop to exact floor width")
	check(floor_node.get_node("CollisionShape2D").shape.size==Vector2(185,90),"original upper gallery collision unchanged")
	floor_node.size = Vector2(157,133)
	skin.refresh()
	check(is_equal_approx(deck.region_rect.size.x*deck.scale.x,157.0),"editable block resizing updates real texture geometry")
	var foundation := skin.get_node("Foundation") as Sprite2D
	check(foundation.visible and is_equal_approx(foundation.scale.x,foundation.scale.y),"deeper ledge extends with separate masonry")
	conservatory.queue_free()
	await get_tree().process_frame
	var observatory := load("res://rooms/wandering_anchor.tscn").instantiate() as Room
	add_child(observatory)
	await get_tree().process_frame
	var lower := observatory.get_node("LowerEntrance") as Block
	var lower_skin := lower.get_node("GallerySkin") as GallerySkin
	var lower_deck := lower_skin.get_node("Deck") as Sprite2D
	check(lower.size==Vector2(760,220) and lower_deck.texture!=null and is_equal_approx(lower_deck.scale.x,lower_deck.scale.y),"observatory keeps original geometry with uniform painted tiles")
	var optional := observatory.get_node("ObservatoryPainting") as TextureRect
	check(optional.stretch_mode==TextureRect.STRETCH_KEEP_ASPECT_COVERED and optional.visible==(optional.texture!=null),"observatory future painting is aspect-safe and optional")
	print("RESULT %d failures" % failures)
	await preload("res://tests/test_shutdown.gd").finish(self,failures)
