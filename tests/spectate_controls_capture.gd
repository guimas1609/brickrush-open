extends SceneTree

func _initialize() -> void:
	call_deferred("capture")

func capture() -> void:
	root.size = Vector2i(1280, 720)
	var selection: Node = root.get_node("GameSelection")
	selection.set("selected_mode", "ai")
	selection.set("selected_map", "rio")
	selection.set("selected_weather", "sun")
	selection.set("selected_car", 3)
	selection.set("launched_from_menu", true)
	var session: Node3D = load("res://scenes/cristo_technic.tscn").instantiate()
	root.add_child(session)
	for frame in range(90): await process_frame
	var grid = session.get_node("AiGrid")
	grid.phase = "racing"
	grid.intro_camera.current = false
	session.cameras.process_mode = Node.PROCESS_MODE_PAUSABLE
	grid.watching_finished = true
	grid.finish_order.append(session.car)
	grid.spectating_other = true
	grid.spectate_panel.show()
	grid._watch_next_unfinished()
	for frame in range(15): await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/spectate_controls_current.png")
	assert(grid.spectate_panel.visible)
	grid._return_to_result()
	assert(grid.result_panel.visible and not grid.spectate_panel.visible)
	print("SPECTATE_CONTROLS_OK")
	quit()
