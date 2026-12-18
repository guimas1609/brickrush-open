extends SceneTree

func _initialize() -> void: call_deferred("run")

func run() -> void:
	root.size = Vector2i(1280, 720)
	var selection = root.get_node("GameSelection")
	selection.selected_mode = "ai"; selection.selected_map = "egypt"; selection.selected_weather = "sunset"; selection.selected_rules = "desleal"; selection.selected_car = selection.index_for("p16lego"); selection.launched_from_menu = true
	var session = load("res://scenes/egypt_pyramids.tscn").instantiate(); root.add_child(session)
	for i in 90: await process_frame
	var grid = session.get_node("AiGrid"); grid.phase = "racing"; grid.intro_camera.current = false
	session.cameras.process_mode = Node.PROCESS_MODE_PAUSABLE; session.cameras.car = session.car; session.cameras.set_view(1)
	var unfair = grid.unfair
	var crate: Node3D = unfair.boxes[0].node
	crate.global_position = session.car.global_position - session.car.global_basis.z * 14.0 + Vector3.UP
	for i in 30: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/unfair_box_bright_current.png")
	print("UNFAIR_VISUAL_OK")
	quit()
