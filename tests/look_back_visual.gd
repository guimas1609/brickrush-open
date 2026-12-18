extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	root.size = Vector2i(1280, 720)
	var selection := root.get_node("GameSelection")
	selection.selected_mode = "training"; selection.selected_map = "rio"; selection.selected_weather = "sun"; selection.launched_from_menu = true
	var session: Node = load("res://scenes/cristo_technic.tscn").instantiate()
	root.add_child(session)
	for i in 90: await process_frame
	session.car.freeze = true
	for view in [0, 1, 2]:
		session.cameras.set_view(view)
		for i in 8: await process_frame
		var camera: Camera3D = [session.cameras.cockpit, session.cameras.chase, session.cameras.distant][view]
		var forward := -camera.global_basis.z
		Input.action_press("look_back")
		for i in 2: await process_frame
		var backward := -camera.global_basis.z
		assert(forward.dot(backward) < -0.7, "Olhar para trás deve funcionar imediatamente em cada câmera")
		if view == 1:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://build/look_back_current.png")
		Input.action_release("look_back")
		for i in 2: await process_frame
		assert(forward.dot(-camera.global_basis.z) > 0.7, "Soltar deve retornar imediatamente à visão anterior")
	print("LOOK_BACK_ALL_VIEWS_OK")
	quit()
