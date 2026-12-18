extends SceneTree

const OUTPUT := "res://build/lighting_lab/"
var failures: int = 0
var samples: Array[Dictionary] = []

func _initialize() -> void:
	call_deferred("run")

func frames(count: int) -> void:
	for i: int in range(count):
		await process_frame

func check(ok: bool, label: String) -> void:
	print(("PASS: " if ok else "FAIL: ") + label)
	if not ok:
		failures += 1

func capture(label: String) -> void:
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(OUTPUT + label + ".png") == OK, "captura " + label)

func place(car: RacingCar, pose: Transform3D) -> void:
	# reset_to is consumed by _integrate_forces, which does not run frozen.
	car.freeze = false
	car.reset_to(pose)
	for i: int in range(90):
		await physics_frame
	car.freeze = true
	car.reset_physics_interpolation()
	check(Vector2(car.position.x, car.position.z).distance_to(Vector2(pose.origin.x, pose.origin.z)) < 0.2 and car.grounded_wheels >= 2, "posição de captura aplicada e pneus apoiados")

func measure(session: Node3D, label: String) -> void:
	await frames(90)
	var times: Array[float] = []
	var start := Time.get_ticks_usec()
	for i: int in range(180):
		var before := Time.get_ticks_usec()
		await process_frame
		times.append((Time.get_ticks_usec() - before) / 1000.0)
	var elapsed := (Time.get_ticks_usec() - start) / 1000000.0
	times.sort()
	samples.append({"case": label, "fps": 180.0 / elapsed, "p95_ms": times[170],
		"split": session.local_players, "physical_cars": 2, "frames": 180,
		"resolution": "1920x1080", "draw_calls": Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)})

func run() -> void:
	var visual := "--visual" in OS.get_cmdline_user_args()
	if visual and DisplayServer.get_name() == "headless":
		quit(2)
		return
	if visual:
		root.size = Vector2i(1920, 1080)
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT))
	for split: bool in [false, true]:
		var session: Node3D = load("res://scenes/lighting_lab.tscn").instantiate()
		root.add_child(session)
		session.start_session("C19.1" if split else "P16.1", split)
		session.car.driver.automated = true
		if session.ai:
			session.ai.set_physics_process(false)
		await frames(120)
		session.car.freeze = true
		session.opponent.freeze = true
		var environment: Environment = session.find_children("*", "WorldEnvironment", false, false)[0].environment
		var rig: Node3D = session.get_node("EnvironmentLighting")
		check(session.lighting_enabled and session.refined, "etapas 1 e 2 ativas")
		check(environment.ssr_enabled and environment.ssr_max_steps == 48, "SSR preservado com tolerância ajustada")
		check(session.asphalt.layers == 1 << 10, "piso separado das capturas de sala")
		check(session.refined_material.get_shader_parameter("stable_reflections") == true, "faixa de rugosidade estável habilitada")
		check(session.refined_material.get_shader_parameter("asphalt_normal").get_image().has_mipmaps(), "normais do piso com mipmaps")
		check(session.lighting_pass.rain_modules.size() == 2 and session.lighting_pass.rain_modules[0].get_child_count() == 10, "nove LEDs e suporte em cada carro")
		check(session.car.find_children("*", "Light3D", true, false).is_empty(), "sem luz presa ao carro ou à câmera")
		check(rig.find_children("*", "ReflectionProbe", false, false).size() == 6, "mesmo orçamento de seis probes")
		var captures_safe := true
		for probe: ReflectionProbe in session.lighting_pass.probes:
			captures_safe = captures_safe and probe.cull_mask == 1 << 9 and probe.update_mode == ReflectionProbe.UPDATE_ONCE
			captures_safe = captures_safe and (probe.reflection_mask & (1 << 10)) == 0 and not probe.box_projection
		check(captures_safe, "probes estáticos sem capturar carros ou o próprio asfalto")
		var original_pose: Transform3D = session.car.transform
		var primary: StandardMaterial3D = session.p161.mat(session.p161.RED)
		var other: StandardMaterial3D = session.opponent_assembly.model.mat(session.p161.RED)
		check(primary != other and primary.albedo_color != other.albedo_color, "materiais independentes após refino")
		var key := InputEventKey.new()
		key.physical_keycode = KEY_L
		key.pressed = true
		session._unhandled_key_input(key)
		check(not session.lighting_enabled and is_equal_approx(environment.tonemap_exposure, 0.86), "L restaura exposição anterior")
		check(is_equal_approx(primary.roughness, 0.36) and not session.lighting_pass.rain_modules[0].visible, "L restaura materiais e lanterna anterior")
		key.echo = true
		session._unhandled_key_input(key)
		check(not session.lighting_enabled, "L ignora repetição automática")
		paused = true
		session.set_lighting(true)
		paused = false
		check(session.car.transform == original_pose and is_equal_approx(primary.roughness, 0.29), "comparação preserva pose e funciona pausada")
		var positions: Array[Vector3] = []
		for probe: ReflectionProbe in session.lighting_pass.probes:
			positions.append(probe.position)
		for i: int in range(8):
			session.set_lighting(false)
			session.set_lighting(true)
		var bounded := true
		for i: int in range(positions.size()):
			bounded = bounded and session.lighting_pass.probes[i].position == positions[i]
		check(bounded and rig.find_children("*", "ReflectionProbe", false, false).size() == 6, "alternância não acumula probes nem deslocamentos")
		var budget := true
		var smooth := true
		for index: int in [0, 30, 60, 90, 120]:
			session.car.position = session.track.points[index] + Vector3.UP * 0.82
			for i: int in range(60):
				var opacity: Array[float] = []
				for lamp: SpotLight3D in rig.lamps:
					opacity.append(lamp.shadow_opacity)
				rig._process(1.0 / 60.0)
				var count := 0
				for lamp_index: int in range(rig.lamps.size()):
					var lamp: SpotLight3D = rig.lamps[lamp_index]
					smooth = smooth and absf(lamp.shadow_opacity - opacity[lamp_index]) <= 0.05
					if lamp.shadow_enabled:
						count += 1
				budget = budget and count <= 3
		check(budget, "máximo de três postes com sombra durante transições")
		check(smooth, "transições de opacidade limitadas por quadro")
		await place(session.car, session.player_spawn)
		check(session.get_node("DrivingEffects").wetness == 0, "spray permanece desligado")
		if visual:
			var mode := "split" if split else "single"
			for enabled: bool in [false, true]:
				session.set_lighting(enabled)
				var version := "after" if enabled else "before"
				await frames(120)
				for view: int in range(3):
					session.cameras.set_view(view)
					if split:
						session.opponent_cameras.set_view(view)
					await frames(30)
					await capture(mode + "_" + version + "_camera%d" % view)
				await measure(session, mode + "_" + version)
			if not split:
				# Same fixed 3/4 view showing both liveries, with no camera light.
				await place(session.opponent, Transform3D(Basis.IDENTITY, Vector3(-39.7, 0.82, -22.5)))
				var review := Camera3D.new()
				review.fov = 54
				session.add_child(review)
				review.position = Vector3(-33.7, 3.2, -13.4)
				review.look_at(Vector3(-41.0, 0.6, -21.5))
				review.make_current()
				for enabled: bool in [false, true]:
					session.set_lighting(enabled)
					await frames(120)
					await capture("two_cars_" + ("after" if enabled else "before"))
				review.queue_free()
				# Under a pole, and at the entry to the bend, all gameplay views.
				for station: int in [0, 1]:
					var pose := Transform3D(Basis.IDENTITY, Vector3(-43, 0.82, -60)) if station == 0 else Transform3D(Basis(Vector3.UP, -PI / 4.0), Vector3(-30.4, 0.82, -105.4))
					await place(session.car, pose)
					for enabled: bool in [false, true]:
						session.set_lighting(enabled)
						await frames(100)
						for view: int in range(3):
							session.cameras.set_view(view)
							await frames(20)
							await capture("station%d_%s_camera%d" % [station, "after" if enabled else "before", view])
				await place(session.car, Transform3D(Basis.IDENTITY, Vector3(-43, 0.82, -60)))
				session.cameras.set_view(1)
				session.car.freeze = false
				session.car.linear_velocity = Vector3(0, 0, -12)
				for i: int in range(180):
					await physics_frame
				check(session.car.position.is_finite() and session.car.linear_velocity.is_finite(), "movimento físico estável com iluminação nova")
				await capture("moving_after")
				await place(session.car, session.player_spawn)
				await frames(80)
				await capture("restored_after")
		session.queue_free()
		await frames(5)
	if visual:
		var file := FileAccess.open(OUTPUT + "report.json", FileAccess.WRITE)
		var report := {"failures": failures, "samples": samples, "adapter": RenderingServer.get_video_adapter_name(), "note": "Short static samples, not full-race FPS."}
		file.store_string(JSON.stringify(report, "  "))
		file.close()
		print(JSON.stringify(report))
	print("LIGHTING_LAB_RESULT failures=", failures)
	quit(0 if failures == 0 else 1)
