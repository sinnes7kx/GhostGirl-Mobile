extends Node
## Opens the room in a real window, poses a moment of play, saves docs/screenshot.png and quits.

func _ready() -> void:
	var room: Node = load("res://rooms/weighed_door.tscn").instantiate()
	add_child(room)
	var player: Player = room.get_node("Player")
	for i in 30:
		await get_tree().physics_frame
	player.global_position = Vector2(220, 620)
	player.facing = 1
	for i in 5:
		await get_tree().physics_frame
	Input.action_press("hook"); await get_tree().physics_frame; Input.action_release("hook")
	for i in 70:
		await get_tree().physics_frame
	Input.action_press("move_right")
	while player.global_position.x < 600.0:
		await get_tree().physics_frame
	Input.action_release("move_right")
	for i in 40:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../docs/screenshot_carry.png"))
	get_tree().quit()
