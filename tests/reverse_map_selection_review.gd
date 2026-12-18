extends SceneTree

func _initialize() -> void: call_deferred("review")

func review() -> void:
	var selection = root.get_node("GameSelection")
	selection.selected_mode = "ai"; selection.selected_map = "rio"; selection.reverse_track = false
	var menu = load("res://scenes/main_menu.tscn").instantiate(); root.add_child(menu); current_scene = menu
	await process_frame
	menu.mode_index = 3; menu.map_index = 4; menu._refresh()
	assert(menu.map_name.text == "RIO REVERSO")
	menu._play()
	while root.get_node("LoadingScreen").loading: await process_frame
	assert(selection.reverse_track and selection.selected_map == "rio")
	assert(current_scene.track.reverse_enabled)
	print("REVERSE MAP SELECTION PASSED")
	quit()
