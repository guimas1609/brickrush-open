extends SceneTree

const OUTPUT := "res://build/water_lab/"
var failures: int = 0
var metrics: Array[Dictionary] = []

func _initialize() -> void:
	call_deferred("run")

func frames(count: int) -> void:
	for i: int in range(count):
		await process_frame

func check(ok: bool, label: String) -> void:
	print(("PASS: " if ok else "FAIL: ") + label)
	if not ok:
		failures += 1

func emit_count(fx: Node3D) -> int:
	var result := 0
	for emitter: GPUParticles3D in fx.drops + fx.mist + fx.splash:
		if emitter.emitting:
			result += 1
	return result

func fake_contacts(car: RacingCar, loose: bool = false) -> void:
	for i: int in range(4):
		car.wheel_contacts[i] = {"position": Vector3(-43 + (-0.9 if i % 2 == 0 else 0.9), 0, -20 + (1 if i >= 2 else -1)), "loose": loose}

func place(car: RacingCar, pose: Transform3D) -> void:
	car.freeze = false
	car.reset_to(pose)
	for i: int in range(90):
		await physics_frame
	car.freeze = true
	car.reset_physics_interpolation()
	check(car.grounded_wheels >= 2, "pneus apoiados antes da passagem")

func snapshot(label: String) -> void:
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(OUTPUT + label + ".png") == OK, "captura " + label)

func hold_spray(session: Node3D, hold: bool) -> void:
	for fx: Node3D in session.tire_sprays:
		fx.set_process(not hold)
		for emitter: GPUParticles3D in fx.drops + fx.mist + fx.splash:
			emitter.speed_scale = 0.0 if hold else 1.0
	if is_instance_valid(session.rain):
		session.rain.speed_scale = 0.0 if hold else 1.0

func passage(session: Node3D, enabled: bool) -> void:
	hold_spray(session, false)
	session.set_spray(enabled)
	await place(session.car, Transform3D(Basis.IDENTITY, Vector3(-43, 0.82, 0)))
	await place(session.opponent, Transform3D(Basis.IDENTITY, Vector3(-43, 0.82, -15)))
	for vehicle: RacingCar in [session.car, session.opponent]:
		vehicle.driver.throttle = 0
		vehicle.driver.brake = 0
		vehicle.freeze = false
		vehicle.linear_velocity = Vector3(0, 0, -25)
	session.cameras.reset_feedback()
	if session.local_players:
		session.opponent_cameras.reset_feedback()
	for i: int in range(180):
		await physics_frame
	check(session.car.linear_velocity.length() > 15 and session.car.position.is_finite(), "passagem física em velocidade de pista")
	session.car.freeze = true
	session.opponent.freeze = true
	hold_spray(session, true)
	await frames(12)

func measure(session: Node3D, label: String) -> void:
	# Frozen physical instant, but particle simulation is resumed at both
	# emitters for a reproducible rendering-cost comparison, not racing FPS.
	hold_spray(session, false)
	await frames(60)
	check(emit_count(session.tire_sprays[0]) > 0 if session.spray_enabled else emit_count(session.tire_sprays[0]) == 0, "amostra mede o estado real de emissão")
	var start := Time.get_ticks_usec()
	var times: Array[float] = []
	for i: int in range(180):
		var before := Time.get_ticks_usec()
		await process_frame
		times.append((Time.get_ticks_usec() - before) / 1000.0)
	var elapsed := (Time.get_ticks_usec() - start) / 1000000.0
	times.sort()
	metrics.append({"case": label, "fps": 180.0 / elapsed, "p95_ms": times[170], "frames": 180,
		"resolution": "1920x1080", "split": session.local_players, "max_tire_particles": 960,
		"draw_calls": Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)})
	hold_spray(session, true)

func run() -> void:
	var visual := "--visual" in OS.get_cmdline_user_args()
	if visual:
		if DisplayServer.get_name() == "headless":
			quit(2)
			return
		root.size = Vector2i(1920, 1080)
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT))
	for split: bool in [false, true]:
		var session: Node3D = load("res://scenes/water_lab.tscn").instantiate()
		root.add_child(session)
		session.start_session("C19.1" if split else "P16.1", split)
		session.car.driver.automated = true
		session.opponent.driver.automated = true
		if session.ai:
			session.ai.set_physics_process(false)
		await frames(120)
		session.car.freeze = true
		session.opponent.freeze = true
		check(session.tire_sprays.size() == 2 and session.lighting_enabled, "dois carros com água e iluminação da etapa 2")
		var fx: Node3D = session.tire_sprays[0]
		var other: Node3D = session.tire_sprays[1]
		check(fx.drops.size() == 4 and fx.mist.size() == 2 and fx.splash.size() == 2 and fx.MAX_PARTICLES == 376, "oito emissores e 376 partículas máximas por carro")
		check(is_equal_approx(fx.quality_scale, 0.75 if split else 1.0), "densidade reduzida em tela dividida")
		check(not session.get_node("DrivingEffects").is_processing(), "efeito antigo suspenso sem emissão duplicada")
		check(session.get_node("DrivingEffects").speed_overlay == null or not session.get_node("DrivingEffects").speed_overlay.visible, "sem água ou vento sobre a lente")
		session.car.linear_velocity = Vector3.ZERO
		fake_contacts(session.car)
		fx._process(0.5)
		check(emit_count(fx) == 0, "carro parado não emite")
		session.car.linear_velocity = Vector3(0, 0, -25)
		fx._process(0.5)
		check(emit_count(fx) == 6, "asfalto molhado em movimento emite gotas e névoa")
		var fast: float = fx.strength[2]
		check(fx.contact_strength(session.car.wheel_contacts[2], 8.0) < fx.contact_strength(session.car.wheel_contacts[2], 25.0), "intensidade cresce com velocidade")
		fx.wetness = 0.35
		fx._process(0.5)
		check(fx.strength[2] < fast, "menos água reduz a intensidade")
		var last_alpha: float = (fx.drops[2].process_material as ParticleProcessMaterial).color.a
		fx.wetness = 0
		fx._process(0.5)
		check(emit_count(fx) == 0, "piso seco não emite")
		check(is_equal_approx((fx.drops[2].process_material as ParticleProcessMaterial).color.a, last_alpha), "parar emissão preserva fade das partículas já lançadas")
		fx.wetness = 0.95
		fake_contacts(session.car, true)
		fx._process(0.5)
		check(emit_count(fx) == 0, "piso solto não levanta spray de asfalto")
		for i: int in range(4):
			session.car.wheel_contacts[i] = {}
		fx._process(0.5)
		check(emit_count(fx) == 0, "sem contato não emite")
		fake_contacts(session.car)
		session.car.linear_velocity = Vector3(0, 0, 15)
		fx._process(0.5)
		check((fx.drops[2].process_material as ParticleProcessMaterial).direction.z < 0, "ré inverte o lançamento de água")
		var current_strength: PackedFloat32Array = fx.strength.duplicate()
		paused = true
		await frames(3)
		check(fx.strength == current_strength and fx.process_mode == Node.PROCESS_MODE_PAUSABLE, "pausa mantém estado do spray")
		paused = false
		fake_contacts(session.opponent)
		session.opponent.linear_velocity = Vector3(0, 0, -25)
		other._process(0.5)
		session.car.reset_to(session.player_spawn)
		check(emit_count(fx) == 0 and fx.strength[2] == 0, "restauração limpa o rastro")
		check(emit_count(other) == 6, "restaurar J1 não apaga o spray de J2")
		var key := InputEventKey.new()
		key.physical_keycode = KEY_G
		key.pressed = true
		session._unhandled_key_input(key)
		check(not session.spray_enabled and not fx.drops[0].visible and not other.drops[0].visible, "G desliga os dois efeitos imediatamente")
		key.echo = true
		session._unhandled_key_input(key)
		check(not session.spray_enabled, "G ignora repetição da tecla")
		for i: int in range(12):
			session.set_spray(true)
			session.set_spray(false)
		check(fx.get_child_count() == 8 and other.get_child_count() == 8, "alternância não acumula emissores")
		var safe := true
		for emitter: GPUParticles3D in fx.drops + fx.mist + fx.splash + other.drops + other.mist + other.splash:
			safe = safe and not emitter.local_coords and emitter.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and emitter.layers & (1 << 9) == 0
		check(safe, "partículas em mundo, sem sombras ou captura estática")
		if visual:
			for emitter: GPUParticles3D in fx.drops + fx.mist + other.drops + other.mist:
				emitter.use_fixed_seed = true
				emitter.seed = 127 + emitter.get_index() * 37
			for enabled: bool in [false, true]:
				await passage(session, enabled)
				check(emit_count(fx) > 0 if enabled else emit_count(fx) == 0, "emissão na passagem " + str(enabled))
				var mode := "split" if split else "single"
				var version := "after" if enabled else "before"
				for view: int in range(3):
					session.cameras.set_view(view)
					if split:
						session.opponent_cameras.set_view(view)
					await frames(15)
					await snapshot(mode + "_" + version + "_camera%d" % view)
				await measure(session, mode + "_" + version)
			if split:
				session.cameras.set_view(0)
				session.opponent_cameras.set_view(2)
				await frames(15)
				await snapshot("split_mixed_after")
			hold_spray(session, false)
			session.car.linear_velocity = Vector3.ZERO
			session.opponent.linear_velocity = Vector3.ZERO
			await frames(80)
			check(emit_count(fx) == 0 and emit_count(other) == 0, "parada encerra emissão nos dois carros")
			await snapshot(("split" if split else "single") + "_stopped_after")
		session.queue_free()
		await frames(5)
	if visual:
		var file := FileAccess.open(OUTPUT + "report.json", FileAccess.WRITE)
		var report := {"failures": failures, "samples": metrics, "adapter": RenderingServer.get_video_adapter_name(), "note": "Short static render samples at a moving-state snapshot; not race FPS."}
		file.store_string(JSON.stringify(report, "  "))
		file.close()
		print(JSON.stringify(report))
	print("WATER_LAB_RESULT failures=", failures)
	quit(0 if failures == 0 else 1)
