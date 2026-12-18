extends SceneTree

const OUTPUT := "res://build/wet_track_lab/"
var failures: int = 0
var reports: Array[Dictionary] = []

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, description: String) -> void:
	print(("PASS: " if ok else "FAIL: ") + description)
	if not ok:
		failures += 1

func frames(count: int) -> void:
	for i: int in range(count):
		await process_frame

func capture(label: String) -> void:
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(OUTPUT + label + ".png") == OK, "captura " + label)

func measure(session: Node3D, label: String) -> void:
	# Warm up separately so shader compilation/probe captures aren't sampled.
	await frames(90)
	var durations: Array[float] = []
	var start := Time.get_ticks_usec()
	for i: int in range(180):
		var before := Time.get_ticks_usec()
		await process_frame
		durations.append(float(Time.get_ticks_usec() - before) / 1000.0)
	var seconds := float(Time.get_ticks_usec() - start) / 1000000.0
	durations.sort()
	reports.append({"case": label, "refined": session.refined,
		"split_screen": session.local_players, "physical_cars": 2,
		"resolution": "1920x1080", "sample_frames": 180,
		"fps": 180.0 / seconds, "p95_frame_ms": durations[170],
		"draw_calls": Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		"adapter": RenderingServer.get_video_adapter_name()})

func run() -> void:
	var graphical := "--visual" in OS.get_cmdline_user_args()
	if graphical and DisplayServer.get_name() == "headless":
		push_error("--visual exige renderização com janela.")
		quit(1)
		return
	if graphical:
		root.size = Vector2i(1920, 1080)
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT))
	for split: bool in [false, true]:
		var session: Node3D = load("res://scenes/wet_track_lab.tscn").instantiate()
		root.add_child(session)
		session.start_session("C19.1" if split else "P16.1", split)
		session.car.driver.automated = true
		if session.ai:
			session.ai.set_physics_process(false)
		await frames(100)
		session.car.freeze = true
		session.opponent.freeze = true
		check(session.asphalt.material_override == session.refined_material, "laboratório inicia com piso refinado")
		check(session.baseline_material.shader.resource_path == "res://assets/shaders/circuit_surface.gdshader", "material anterior preservado")
		check(session.refined_material.get_shader_parameter("wetness") == session.baseline_material.get_shader_parameter("wetness"), "mesma umidade visual")
		var effects: Node = session.get_node("DrivingEffects")
		check(effects.wetness == 0 and (effects.speed_overlay == null or not effects.speed_overlay.visible), "spray e gotas continuam desligados")
		check(session.assembly.identity.prototype_name == ("C19.1" if split else "P16.1"), "seleção dos protótipos preservada")
		check(session.split_views.size() == (2 if split else 0), "modo de câmera preservado")
		var collider: Shape3D = session.track.get_node("Generated/Asphalt").get_child(1).shape
		var baseline_pose: Transform3D = session.car.transform
		var key := InputEventKey.new()
		key.physical_keycode = KEY_B
		key.pressed = true
		session._unhandled_key_input(key)
		check(not session.refined and session.asphalt.material_override == session.baseline_material, "B alterna para material anterior")
		key.echo = true
		session._unhandled_key_input(key)
		check(not session.refined, "repetição de tecla não alterna novamente")
		paused = true
		session.set_refined(true)
		paused = false
		check(session.car.transform == baseline_pose and session.track.get_node("Generated/Asphalt").get_child(1).shape == collider, "comparação não altera posição nem colisão")
		if graphical:
			var mode := "split" if split else "single"
			for refined: bool in [false, true]:
				session.set_refined(refined)
				var variant := "new" if refined else "before"
				for camera: int in range(3):
					session.cameras.set_view(camera)
					if split:
						session.opponent_cameras.set_view(camera)
					await frames(25)
					await capture("%s_%s_camera%d" % [mode, variant, camera])
				await measure(session, mode + "_" + variant)
			if not split:
				# Fixed second location near a pole plus a moving comparison.
				for refined: bool in [false, true]:
					session.set_refined(refined)
					var variant := "new" if refined else "before"
					var pose := Transform3D(Basis(Vector3.UP, -PI / 4.0), Vector3(-30.4, 0.82, -105.4))
					session.car.reset_to(pose)
					session.cameras.set_view(1)
					await frames(60)
					await capture("bend_" + variant)
					session.car.reset_to(session.player_spawn)
					session.car.freeze = false
					session.car.linear_velocity = Vector3(0, 0, -10)
					for i: int in range(100):
						await physics_frame
					check(session.car.position.is_finite(), "movimento estável com " + variant)
					await capture("moving_" + variant)
					session.car.freeze = true
		session.queue_free()
		await frames(3)
	# Opening the ordinary scene must not pick up laboratory materials.
	var ordinary: Node3D = load("res://scenes/prototype_duel.tscn").instantiate()
	root.add_child(ordinary)
	ordinary.start_session("P16.1", false)
	var ordinary_material: ShaderMaterial = ordinary.track.get_node("Generated/Asphalt").get_child(0).material_override
	check(ordinary_material.shader.resource_path == "res://assets/shaders/circuit_surface.gdshader", "cena normal permanece inalterada após laboratório")
	ordinary.queue_free()
	await frames(3)
	if graphical:
		var report := {"failures": failures, "samples": reports, "note": "Static short samples; not full-race or moving FPS guarantees."}
		var file := FileAccess.open(OUTPUT + "report.json", FileAccess.WRITE)
		file.store_string(JSON.stringify(report, "  "))
		file.close()
		print(JSON.stringify(report))
	print("WET_LAB_RESULT failures=", failures)
	quit(0 if failures == 0 else 1)
