extends SceneTree

var failures: int = 0

func _initialize() -> void:
	call_deferred("_run")

func check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: ", label)
	else:
		push_error("FAIL: " + label)
		failures += 1

func frames(count: int) -> void:
	for i: int in range(count):
		await physics_frame

func _run() -> void:
	var session: Node3D = load("res://scenes/test_area.tscn").instantiate()
	root.add_child(session)
	var car: RacingCar = session.car
	car.driver.automated = true
	var interior: Node3D = car.get_node("CockpitInterior")
	await frames(120)
	check(car.grounded_wheels == 4, "telemetria reconhece quatro rodas apoiadas")
	check(car.surface_roughness < 0.01 and car.tire_slip < 0.01, "piso liso em repouso não gera rugosidade ou derrapagem")
	check(interior.display.text.contains("RPM"), "painel do cockpit atualiza")
	if "--capture" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless":
		session.cameras.cockpit.make_current()
		await process_frame
		await RenderingServer.frame_post_draw
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build"))
		root.get_texture().get_image().save_png("res://build/cockpit.png")
		print("Captura salva: build/cockpit.png")
	car.driver.throttle = 0.7
	car.driver.steering = 0.25
	await frames(180)
	check(car.local_acceleration.is_finite() and car.local_acceleration.length() <= 45.01, "aceleração de feedback é finita e limitada")
	check(absf(interior.wheel.rotation.z) > 0.01, "volante acompanha esterçamento")
	check(session.cameras.cockpit_motion.length() < 0.1, "movimento de câmera permanece sutil")
	var sound: Node = null
	for child: Node in session.get_children():
		if child.get_script() == preload("res://scripts/engine_sound.gd"):
			sound = child
	if DisplayServer.get_name() != "headless":
		check(sound != null and sound.players.size() == 6, "seis camadas de áudio inicializadas")
		check(sound.player.playing and sound.wind.playing, "motor e vento reproduzem em loop")
		sound.muted = true
		await process_frame
		await process_frame
		check(sound.player.volume_db <= -79 and sound.tires.volume_db <= -79, "silenciar atua em todas as camadas contínuas")
	paused = true
	var wheel_angle: float = interior.wheel.rotation.z
	await process_frame
	await process_frame
	check(is_equal_approx(wheel_angle, interior.wheel.rotation.z), "pausa interrompe animação do cockpit")
	paused = false
	session._reset()
	await frames(120)
	check(car.tire_slip < 0.01 and car.local_acceleration.length() < 1.0, "reset limpa feedback de movimento")
	session.queue_free()
	await process_frame
	await create_timer(0.05).timeout
	print("Imersão: %d falhas" % failures)
	quit(0 if failures == 0 else 1)
