extends SceneTree

func _initialize() -> void:
	call_deferred("capture")

func capture() -> void:
	root.size = Vector2i(1280, 720)
	var refinement := "--p163lego" in OS.get_cmdline_user_args()
	if refinement: root.get_node("GameSelection").selected_car=root.get_node("GameSelection").index_for("p163lego")
	root.add_child(load("res://scenes/main_menu.tscn").instantiate())
	for frame in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_viewport().get_texture().get_image()
	image.save_png("res://build/refinement/after_garage.png" if refinement else "res://build/menu_main.png")
	quit()
