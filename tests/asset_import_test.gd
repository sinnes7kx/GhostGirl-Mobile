extends Node
## After editor import, verify actual imported textures, not just filenames.
var failures := 0
func _ready() -> void:
	_run.call_deferred()
func _run() -> void:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://tests/raster_asset_baseline.json"))
	if not parsed is Dictionary:
		push_error("Asset baseline missing or unreadable")
		await preload("res://tests/test_shutdown.gd").finish(self,1)
		return
	var count := 0
	var reference_count := 0
	for name in parsed:
		if String(name).get_extension().to_lower() not in ["png","jpg","jpeg","webp"]:
			continue
		var path := "res://"+str(name)
		# Concept references and documentation are intentionally not imported.
		# The separate source hash audit still verifies every one of these files.
		if (path.begins_with("res://art/concept/") and FileAccess.file_exists("res://art/concept/.gdignore")) or (path.begins_with("res://docs/") and FileAccess.file_exists("res://docs/.gdignore")):
			reference_count += 1
			continue
		var texture := ResourceLoader.load(path,"Texture2D",ResourceLoader.CACHE_MODE_IGNORE) as Texture2D
		count += 1
		if texture==null or texture.get_width()<=0 or texture.get_height()<=0:
			failures += 1
			print("FAIL missing or invalid imported texture ",path)
	print("Imported texture audit: %d runtime textures checked, %d ignored reference images source-audited, %d failed" % [count,reference_count,failures])
	await preload("res://tests/test_shutdown.gd").finish(self,failures)
