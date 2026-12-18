extends SceneTree

func _initialize() -> void: call_deferred("review")

func review() -> void:
	var selection = root.get_node("GameSelection")
	selection.selected_mode = "ai"; selection.selected_map = "rio"; selection.selected_weather = "sun"
	var menu = load("res://scenes/main_menu.tscn").instantiate()
	root.add_child(menu); current_scene = menu
	await process_frame
	menu.mode_index = 3; menu.map_index = 0
	menu._play()
	var screen = root.get_node("LoadingScreen")
	assert(screen.loading and AudioServer.is_bus_mute(AudioServer.get_bus_index("Master")))
	while screen.loading: await process_frame
	assert(current_scene != null and current_scene.started and current_scene.has_node("AiGrid"))
	assert(not AudioServer.is_bus_mute(AudioServer.get_bus_index("Master")))
	print("LOADING TRANSITION REVIEW PASSED")
	quit()
