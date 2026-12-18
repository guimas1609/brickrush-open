extends SceneTree

func _initialize() -> void:
	call_deferred("capture")

func capture() -> void:
	root.size = Vector2i(1280, 720)
	var selection: Node = root.get_node("GameSelection")
	selection.set("selected_mode", "ai")
	selection.set("selected_map", "rio")
	selection.set("selected_weather", "sun")
	selection.set("selected_car", 3)
	selection.set("launched_from_menu", true)
	var session: Node3D = load("res://scenes/cristo_technic.tscn").instantiate() as Node3D
	root.add_child(session)
	# The circuit finishes its deferred environment/camera setup after _ready.
	for frame in range(90):
		await process_frame
	var grid := session.get_node_or_null("AiGrid")
	assert(grid != null, "A grade de IA nao foi criada")
	assert(grid.cars.size() == 9, "A grade deve ter nove adversarios")
	assert(grid.grid_slots.size() == 10 and grid.grid_slots.duplicate().all(func(slot): return grid.grid_slots.count(slot) == 1), "As dez posicoes devem ser unicas")
	assert(grid.intro_camera.current and grid.cars.all(func(bot): return not bot.visible), "A abertura deve mostrar apenas o carro do jogador")
	for bot in grid.cars:
		assert(session.car.global_position.distance_to(bot.global_position) > 4.0, "Os carros nao devem nascer sobrepostos")
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build"))
	root.get_texture().get_image().save_png("res://build/ai_grid_player_intro_current.png")
	print("AI_GRID ", grid.cars.size(), " PLAYER_SLOT ", grid.grid_slots[9])
	quit()
