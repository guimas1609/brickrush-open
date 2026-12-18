extends SceneTree

func _initialize() -> void:
	call_deferred("run_review")

func run_review() -> void:
	root.size = Vector2i(1280, 720)
	var selection := root.get_node("GameSelection")
	var car = load("res://scripts/car.gd").new()
	root.add_child(car)
	selection.explosion_enabled = false
	car.durability = 1
	car._apply_collision_damage()
	assert(car.durability == 1 and not car.broken)
	selection.explosion_enabled = true
	car._apply_collision_damage()
	assert(car.durability == 0 and car.broken)
	car.queue_free()
	var menu = load("res://scenes/main_menu.tscn").instantiate()
	root.add_child(menu)
	await process_frame
	menu._show_garage()
	for i in range(5): await process_frame
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build"))
	root.get_texture().get_image().save_png("res://build/explosion_option_current.png")
	print("EXPLOSION OPTION REVIEW PASSED")
	quit()
