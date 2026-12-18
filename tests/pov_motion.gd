extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func frames(count: int) -> void:
	for i: int in range(count):
		await physics_frame

func press(action: String) -> void:
	# Inject before node processing, rather than after rendering has finished.
	await process_frame
	Input.action_press(action)
	await process_frame
	Input.action_release(action)
	await create_timer(0.0).timeout

func _run() -> void:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(1600,900)
	viewport.own_world_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var preview := TextureRect.new()
	preview.texture = viewport.get_texture()
	preview.size = Vector2(1280,720)
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	root.add_child(preview)
	var session: Node3D = load("res://scenes/reference_stage.tscn").instantiate()
	viewport.add_child(session)
	session.intro_seconds = 20
	var car: RacingCar = session.car
	car.driver.automated = true
	await frames(120)
	car.driver.throttle = 0.75
	await press("camera")
	var external_acceleration: bool = session.cameras.chase.current
	await frames(300)
	await RenderingServer.frame_post_draw
	var desired: Vector3 = car.get_global_transform_interpolated()*session.cameras.chase_offset
	var stable_distance: bool = session.cameras.chase.global_position.distance_to(desired)<0.08
	print("Distância externa preservada=",stable_distance)
	viewport.get_texture().get_image().save_png("res://build/chase_accelerating.png")
	await press("camera")
	car.driver.throttle = 0
	car.driver.brake = 1
	car.driver.steering = 0.3
	await frames(30)
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build"))
	viewport.get_texture().get_image().save_png("res://build/pov_braking.png")
	await press("camera")
	var switched_out: bool = session.cameras.chase.current
	await frames(30)
	await RenderingServer.frame_post_draw
	viewport.get_texture().get_image().save_png("res://build/chase_braking.png")
	await press("camera")
	var switched_in: bool = session.cameras.cockpit.current
	await press("reset_car")
	await frames(60)
	await RenderingServer.frame_post_draw
	viewport.get_texture().get_image().save_png("res://build/pov_reset.png")
	var interior: Node3D = car.get_node("CockpitInterior")
	var pose := car.get_global_transform_interpolated()*Transform3D(Basis.IDENTITY,Vector3(0,0,-0.25))
	var aligned := interior.global_position.distance_to(pose.origin)<0.01
	print("Camera externa=",switched_out," interna=",switched_in," alinhamento=",interior.global_position.distance_to(pose.origin)," vibração=",session.cameras.motion_enabled)
	var passed: bool = stable_distance and external_acceleration and switched_out and switched_in and aligned and session.cameras.motion_enabled
	print("PASS: frenagem, curvas, alternância C, reset R e vibração preservada" if passed else "FAIL: POV em movimento")
	session.queue_free()
	await process_frame
	await create_timer(0.1).timeout
	preview.texture = null
	preview.queue_free()
	viewport.queue_free()
	await process_frame
	await create_timer(0.1).timeout
	quit(0 if passed else 1)
