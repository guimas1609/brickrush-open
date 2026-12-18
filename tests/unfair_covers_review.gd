extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	root.size = Vector2i(1280, 720)
	var menu = load("res://scenes/main_menu.tscn").instantiate()
	root.add_child(menu)
	for frame in 10: await process_frame
	menu.mode_index = 2
	menu._show_garage()
	for index in [0, 1]:
		menu.map_index = index; menu._refresh()
		for frame in 5: await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://build/map_cover_%d_current.png" % index)
		assert(menu.map_image.texture != null)
	menu.queue_free()
	await process_frame
	var selection = root.get_node("GameSelection")
	selection.selected_mode = "ai"; selection.selected_map = "rio"; selection.selected_weather = "sun"; selection.selected_car = 3; selection.selected_rules = "desleal"; selection.launched_from_menu = true
	var session = load("res://scenes/cristo_technic.tscn").instantiate()
	root.add_child(session)
	for frame in 90: await process_frame
	var grid = session.get_node("AiGrid")
	var unfair = grid.unfair
	assert(is_instance_valid(unfair))
	grid.phase = "racing"
	var player = session.car
	var bot = grid.cars[0]
	for effect in ["chicken", "toolbox", "lock", "oil", "slow", "reverse"]:
		unfair._hit(bot, player, effect, .1)
		assert(unfair.states[player].effect == effect)
		assert(is_instance_valid(unfair.states[player].effect_node))
		unfair._hit(bot, player, "lock", 1.0)
		assert(unfair.states[player].effect == effect)
		unfair._physics_process(.2)
		assert(unfair.states[player].effect == "" and player.get_meta("unfair_effect") == "")
	unfair.states[player].item = "toolbox"; unfair._use(player)
	assert(unfair.hazards.size() == 1 and unfair.hazards[0].item == "toolbox")
	unfair._launch(player, bot, "chicken")
	assert(unfair.shots.size() == 1 and unfair.shots[0].effect == "chicken")
	unfair.states[player].item = "shield"; unfair._use(player)
	unfair._hit(bot, player, "lock", 1.0)
	assert(unfair.states[player].shield == 0 and unfair.states[player].effect == "")
	unfair._hit(bot, player, "chicken", 2.5)
	grid.phase = "racing"; grid.intro_camera.current = false
	grid.spectating_other = false; session.cameras.process_mode = Node.PROCESS_MODE_PAUSABLE; session.cameras.car = player; session.cameras.set_view(1)
	for frame in 10: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/unfair_chicken_current.png")
	print("UNFAIR_AND_COVERS_OK")
	quit()
