extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	root.size = Vector2i(1280, 720)
	var args := OS.get_cmdline_user_args()
	var stage := args[0] if args.size() > 0 else "before"
	var weather := args[1] if args.size() > 1 else "sunset"
	var quality := int(args[2]) if args.size() > 2 else 2
	var selection = root.get_node("GameSelection")
	selection.selected_mode = "ai"; selection.selected_map = "egypt"; selection.selected_weather = weather; selection.graphics_quality = quality; selection.selected_car = selection.index_for("p16lego"); selection.selected_rules = "normal"; selection.launched_from_menu = true
	var session = load("res://scenes/egypt_pyramids.tscn").instantiate()
	root.add_child(session)
	for frame in 90: await process_frame
	var grid = session.get_node("AiGrid")
	var district = session.find_child("BrickSphinxDistrict", true, false)
	if stage != "before":
		assert(district != null and district.get_meta("road_clearance") >= 10.0, "O cenário deve ficar afastado da pista e da área de escape")
		assert(district.find_child("EgyptBrickWallCollision", true, false) != null, "O muro deve ter colisão")
	grid.phase = "racing"; grid.intro_camera.current = false
	for bot in grid.cars: bot.visible = true
	var site = load("res://scripts/egypt_layout.gd").sphinx_site()
	var index: int = session.track.nearest_index(Vector3(site.faces.x, 0, site.faces.y))
	if args.size() > 3:
		index = int(session.track.points.size() * float(args[3]))
	var pose: Transform3D = session.track.road_transform(posmod(index - 12, session.track.points.size()))
	session.car.freeze = true; session.car.global_transform = pose; session.car.reset_physics_interpolation()
	session.cameras.process_mode = Node.PROCESS_MODE_PAUSABLE; session.cameras.car = session.car; session.cameras.reset_feedback(); session.cameras.set_view(1)
	for frame in 45: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/egypt_brick_%s_%s_q%d_race.png" % [stage, weather, quality])
	for view in [1, 0]:
		session.cameras.set_view(view)
		for frame in 10: await process_frame
		var started := Time.get_ticks_usec()
		for frame in 60: await process_frame
		var milliseconds := float(Time.get_ticks_usec() - started) / 60000.0
		print("BRICK_FRAME_MS ", stage, " ", weather, " q", quality, " view=", view, " ms=", milliseconds)
	var camera := Camera3D.new(); camera.far = 7500; camera.fov = 52
	session.add_child(camera)
	camera.global_position = pose * Vector3(18, 18, 23)
	camera.look_at(pose * Vector3(0, 3, -15), Vector3.UP); camera.make_current()
	for frame in 20: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/egypt_brick_%s_%s_q%d_overview.png" % [stage, weather, quality])
	print("BRICK_REVIEW stage=", stage, " weather=", weather, " quality=", quality, " index=", index)
	quit()
