extends SceneTree

func _initialize() -> void: call_deferred("review")

func review() -> void:
	root.size = Vector2i(1280, 720)
	var selection = root.get_node("GameSelection")
	selection.selected_mode = "ai"; selection.selected_map = "rio"; selection.selected_weather = "sun"; selection.selected_rules = "desleal"; selection.launched_from_menu = true
	var session = load("res://scenes/cristo_technic.tscn").instantiate(); root.add_child(session)
	for i in 40: await process_frame
	var grid = session.get_node("AiGrid")
	var unfair = grid.unfair
	var counts := {}
	for i in 900:
		var item: String = unfair._draw_item(session.car)
		counts[item] = counts.get(item, 0) + 1
	for item in unfair.ITEMS: assert(counts.get(item, 0) == 100)
	unfair._drop(session.car, "spring")
	var trap: Node3D = unfair.hazards.back().node
	var camera := Camera3D.new(); session.add_child(camera)
	camera.global_position = trap.global_position + Vector3(3.8, 3.0, 4.6)
	camera.look_at(trap.global_position + Vector3.UP * .6, Vector3.UP); camera.make_current()
	for i in 4: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/unfair_spring_current.png")
	print("SPRING REVIEW AND ITEM DISTRIBUTION PASSED ", counts)
	quit()
