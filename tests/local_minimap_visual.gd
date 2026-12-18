extends SceneTree

func _initialize() -> void:
	call_deferred("capture")

func capture() -> void:
	root.size = Vector2i(1280, 720)
	var selection: Node = root.get_node("GameSelection")
	selection.set("selected_mode", "local")
	selection.set("selected_laps", 5)
	selection.set("launched_from_menu", false)
	var session: Node3D = load("res://scenes/cristo_technic.tscn").instantiate() as Node3D
	root.add_child(session)
	await process_frame
	session.start_session(0, 3, 4)
	for frame in range(3):
		await process_frame
	assert(session.duo != null, "Sessao local nao foi criada")
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build"))
	root.get_texture().get_image().save_png("res://build/local_minimap.png")
	quit()
