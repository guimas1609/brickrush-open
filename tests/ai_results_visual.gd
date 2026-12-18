extends SceneTree

func _initialize() -> void:
	call_deferred("capture")

func capture() -> void:
	root.size = Vector2i(1280, 720)
	var selection = root.get_node("GameSelection")
	selection.selected_mode = "ai"
	selection.selected_map = "rio"
	selection.selected_weather = "sun"
	selection.launched_from_menu = true
	var session = load("res://scenes/cristo_technic.tscn").instantiate()
	root.add_child(session)
	for i in range(60): await process_frame
	var grid = session.get_node("AiGrid")
	grid.watching_finished = true
	grid.finish_order.append(session.car)
	grid.result_title.text = "VOCÊ VENCEU!"
	grid._update_board()
	grid.result_panel.show()
	for i in range(5): await process_frame
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build"))
	root.get_texture().get_image().save_png("res://build/ai_results_current.png")
	assert(grid.final_rows.size() == 10)
	assert(grid.final_rows[0].text.contains("VOCÊ"))
	print("AI RESULTS REVIEW PASSED")
	quit()
