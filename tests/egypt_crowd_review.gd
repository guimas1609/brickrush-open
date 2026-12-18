extends SceneTree

func _initialize() -> void:
	call_deferred("capture")

func capture() -> void:
	root.size = Vector2i(1280, 720)
	var args := OS.get_cmdline_user_args()
	var stage := args[0] if not args.is_empty() else "before"
	var directory := "res://build/egypt/crowd_review"
	DirAccess.make_dir_recursive_absolute(directory)
	var session: Node3D = load("res://scenes/egypt_pyramids.tscn").instantiate()
	root.add_child(session)
	for frame in 90:
		await physics_frame
	session.car.freeze = true
	var stand: Node3D = session.find_child("DesertGrandstand_0", true, false)
	var spectators := 0
	for node in session.find_children("DesertGrandstand_*", "Node3D", true, false):
		spectators+=int(node.get_meta("spectator_count",36))
	print("CROWD_REVIEW spectators=",spectators)
	for canvas: CanvasLayer in session.find_children("*", "CanvasLayer", true, false):
		canvas.hide()
	var camera := Camera3D.new()
	camera.fov = 55
	session.add_child(camera)
	camera.make_current()
	for view in ["front", "detail", "trackside"]:
		var offset := Vector3(17, 9, -29)
		var target := Vector3(0, 3.2, 4)
		if view == "detail":
			offset = Vector3(5, 4, -9)
			target = Vector3(0, 3, 4)
		elif view == "trackside":
			offset = Vector3(-28, 2.2, -12)
			target = Vector3(0, 3, 3)
		camera.global_position = stand.to_global(offset)
		camera.look_at(stand.to_global(target))
		for frame in 25:
			await process_frame
		await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png(directory + "/" + stage + "_" + view + ".png") == OK)
		print("CROWD_REVIEW ", stage, " ", view," draw_calls=",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," primitives=",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	# Also capture the stock chase camera while passing the first grandstand.
	var index: int = session.track.nearest_index(stand.position)
	session.car.transform = session.track.road_transform(index - 6)
	session.car.reset_physics_interpolation()
	session.cameras.reset_feedback()
	session.cameras.set_view(1)
	for canvas: CanvasLayer in session.find_children("*", "CanvasLayer", true, false):
		canvas.show()
	for frame in 60:
		await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(directory + "/" + stage + "_gameplay.png") == OK)
	print("CROWD_REVIEW ", stage, " gameplay")
	if stage=="after":
		var with_crowd := Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		var stands := session.find_children("DesertGrandstand_*","Node3D",true,false)
		for node: Node3D in stands: node.hide()
		for frame in 12: await process_frame
		await RenderingServer.frame_post_draw
		var without_crowd := Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		print("CROWD_RENDER_COST gameplay_total_draw_calls=",with_crowd," hidden_crowd_draw_calls=",without_crowd," delta=",with_crowd-without_crowd)
		for node: Node3D in stands: node.show()
		# Review the cheap long-distance silhouette with the same saved kit.
		for canvas: CanvasLayer in session.find_children("*", "CanvasLayer", true, false): canvas.hide()
		camera.make_current()
		camera.fov=30
		camera.global_position=stand.to_global(Vector3(0,110,-230))
		camera.look_at(stand.to_global(Vector3(0,3,3)))
		for frame in 25: await process_frame
		await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png(directory+"/after_distance.png")==OK)
	quit()
