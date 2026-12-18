extends SceneTree

func _initialize() -> void:
	call_deferred("capture")

func capture() -> void:
	root.size = Vector2i(1280, 720)
	var menu: Control = load("res://scenes/main_menu.tscn").instantiate() as Control
	root.add_child(menu)
	for frame in range(4):
		await process_frame
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build"))
	root.get_texture().get_image().save_png("res://build/menu_modes.png")
	quit()
