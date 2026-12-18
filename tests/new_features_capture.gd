extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	root.size = Vector2i(1280,720)
	var selection := root.get_node("GameSelection")
	selection.selected_mode = "ai"
	selection.selected_map = "rio"
	selection.launched_from_menu = true
	var session: Node = load("res://scenes/cristo_technic.tscn").instantiate()
	root.add_child(session)
	for frame in 100: await process_frame
	var grid: Node = session.get_node("AiGrid")
	assert(grid.cars.size() == 9)
	grid.watching_finished = true
	grid.finish_order.append(session.car)
	grid.result_title.text = "VOCÊ VENCEU!"
	grid._update_board()
	grid.result_panel.show()
	for frame in 3: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/result_ranking_current.png")
	print("RESULT_RANKING_OK")
	quit()
