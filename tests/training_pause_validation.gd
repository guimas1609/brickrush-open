extends SceneTree

func _initialize() -> void:
	call_deferred("check_game")

func check_game() -> void:
	root.size = Vector2i(1280, 720)
	var selection := root.get_node("GameSelection")
	selection.selected_mode = "training"
	selection.selected_map = "rio"
	selection.launched_from_menu = true
	var session: Node = load("res://scenes/cristo_technic.tscn").instantiate()
	root.add_child(session)
	for frame in 60: await process_frame
	assert(session.started and session.track.points.size() > 0)
	assert(session.track.visible and session.track.get_node_or_null("Generated") != null)
	paused = true
	session.pause_menu.show()
	for frame in 5: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/training_pause_current.png")
	assert(session.pause_menu.visible)
	session._resume_game()
	assert(not paused and not session.pause_menu.visible)
	print("TRAINING_PAUSE_OK")
	quit()
