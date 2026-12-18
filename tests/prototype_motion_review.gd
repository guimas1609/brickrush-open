extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	root.set_flag(Window.FLAG_BORDERLESS,true)
	root.position = Vector2i.ZERO
	root.size = Vector2i(1920,1080)
	var session: Node3D = load("res://scenes/prototype_duel.tscn").instantiate()
	root.add_child(session)
	session.start_session("P16.1")
	var driver := PrototypeAI.new()
	driver.car = session.car
	driver.other = session.opponent
	driver.track = session.track
	session.add_child(driver)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/prototype_review/moving"))
	for view: int in range(3):
		session.cameras.set_view(view)
		for i: int in range(150):
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://build/prototype_review/moving/camera_%d.png" % view)
	session._reset()
	for i: int in range(60):
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/prototype_review/moving/after_reset.png")
	print("MOTION_REVIEW completed, no errors")
	session.queue_free()
	await process_frame
	quit()
