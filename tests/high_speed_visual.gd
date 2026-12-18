extends SceneTree
func _initialize() -> void:
	call_deferred("_run")
func _run() -> void:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(1600,900)
	viewport.own_world_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var session: Node3D = load("res://scenes/reference_stage.tscn").instantiate()
	viewport.add_child(session)
	var car: RacingCar = session.car
	car.driver.automated = true
	car.reset_to(Transform3D(Basis.IDENTITY,Vector3(-43,0.82,70)))
	await create_timer(1.0).timeout
	car.linear_velocity = Vector3(0,0,-25)
	car.driver.throttle = 1
	session.cameras.cockpit_active = false
	session.cameras.chase.make_current()
	var ticks := 0
	while car.linear_velocity.length()*3.6<200 and ticks<1000 and car.position.z> -73:
		await physics_frame
		ticks += 1
	await RenderingServer.frame_post_draw
	viewport.get_texture().get_image().save_png("res://build/speed_200_chase.png")
	var fx: Node3D = session.get_node("DrivingEffects")
	var intensity: float = fx.speed_overlay.material.get_shader_parameter("strength")
	var passed: bool = car.linear_velocity.length()*3.6>=200 and intensity>0.97 and session.cameras.chase.fov>52.0
	print("Speed km/h=",car.linear_velocity.length()*3.6," effect=",intensity," fov=",session.cameras.chase.fov)
	session.cameras.cockpit_active = true
	session.cameras.cockpit.make_current()
	await RenderingServer.frame_post_draw
	viewport.get_texture().get_image().save_png("res://build/speed_200_cockpit.png")
	print("PASS: 200 km/h reais com efeito e abertura de câmera" if passed else "FAIL: velocidade/efeitos")
	session.queue_free()
	await process_frame
	await create_timer(0.1).timeout
	viewport.queue_free()
	await process_frame
	quit(0 if passed else 1)
