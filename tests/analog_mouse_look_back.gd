extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func horizontal_dot(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x, a.z).normalized().dot(Vector2(b.x, b.z).normalized())

func run() -> void:
	root.size = Vector2i(1280,720)
	var selection := root.get_node("GameSelection")
	selection.selected_mode = "training"; selection.selected_map = "rio"; selection.selected_weather = "sun"; selection.launched_from_menu = true
	var session: Node = load("res://scenes/cristo_technic.tscn").instantiate(); root.add_child(session)
	for i in 90: await process_frame
	session.car.freeze = true
	var rig: Node = session.cameras
	for view in [0, 1, 2]:
		rig.set_view(view)
		for i in 15: await process_frame
		var camera: Camera3D = [rig.cockpit, rig.chase, rig.distant][view]
		var original := -camera.global_basis.z
		Input.action_press("look_left", 1.0)
		for i in 30: await process_frame
		print("ANALOG_VIEW ", view, " yaw=", rig.look_angles.x, " dot=", horizontal_dot(original, -camera.global_basis.z))
		assert(horizontal_dot(original, -camera.global_basis.z) < -0.90, "Analógico deve alcançar 180 graus")
		if view == 1 and DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://build/analog_rear_current.png")
		Input.action_release("look_left")
		for i in 30: await process_frame
		assert(horizontal_dot(original, -camera.global_basis.z) > 0.90, "Analógico deve voltar ao centro")
		var press := InputEventMouseButton.new(); press.button_index = MOUSE_BUTTON_RIGHT; press.pressed = true; rig._input(press)
		var motion := InputEventMouseMotion.new(); motion.relative = Vector2(600, 0); rig._input(motion)
		for i in 30: await process_frame
		assert(horizontal_dot(original, -camera.global_basis.z) < -0.90, "Mouse deve alcançar 180 graus")
		press.pressed = false; rig._input(press)
		for i in 30: await process_frame
		assert(horizontal_dot(original, -camera.global_basis.z) > 0.90, "Mouse deve voltar ao soltar")
	print("ANALOG_MOUSE_BACK_ALL_VIEWS_OK")
	quit()
