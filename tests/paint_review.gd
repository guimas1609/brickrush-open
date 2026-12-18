extends SceneTree

const OUTPUT := "res://build/paint_review/"
var failures := 0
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

func place(car: RacingCar, pose: Transform3D) -> void:
	car.freeze = false
	car.reset_to(pose)
	for i: int in range(90):
		await physics_frame
	car.freeze = true
	car.reset_physics_interpolation()
	check(car.grounded_wheels >= 2, "carro apoiado para comparação")

func capture(label: String) -> void:
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(OUTPUT + label + ".png") == OK, "print " + label)

func measure(label: String) -> void:
	await frames(60)
	var start := Time.get_ticks_usec()
	var times: Array[float] = []
	for i: int in range(180):
		var before := Time.get_ticks_usec()
		await process_frame
		times.append((Time.get_ticks_usec() - before) / 1000.0)
	times.sort()
	samples.append({"case": label, "fps": 180000000.0 / (Time.get_ticks_usec() - start),
		"p95_ms": times[170], "frames": 180, "resolution": "1920x1080"})

func run() -> void:
	var visual := "--visual" in OS.get_cmdline_user_args()
	if visual:
		root.size = Vector2i(1920, 1080)
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT))
	for split: bool in [false, true]:
		var session: Node3D = load("res://scenes/paint_review_lab.tscn").instantiate()
		root.add_child(session)
		session.start_session("C19.1" if split else "P16.1", split)
		session.car.driver.automated = true
		session.opponent.driver.automated = true
		if session.ai:
			session.ai.set_physics_process(false)
		session.set_lens(false)
		await frames(90)
		var env: Environment = session.find_children("*", "WorldEnvironment", false, false)[0].environment
		check(is_equal_approx(env.ambient_light_energy, session.look.ambient_energy), "equilíbrio ambiente recuperado da luz anterior")
		check(is_equal_approx(env.tonemap_exposure, session.look.exposure), "exposição anterior sem clarear por luz de câmera")
		check(session.refined_material.get_shader_parameter("stable_reflections") == true and session.asphalt.layers == 1 << 10, "poças e camada de reflexo estável preservadas")
		check(env.ssr_enabled and env.ssr_max_steps == 48, "correção de SSR preservada")
		var rig: Node3D = session.get_node("EnvironmentLighting")
		check(rig.find_children("*", "ReflectionProbe", false, false).size() == 6 and rig.look.shadow_lamps == 3, "mesmo orçamento de seis probes e três postes com sombra")
		check(session.car.get_children().filter(func(n: Node) -> bool: return n is Light3D).is_empty(), "sem luz artificial presa ao carro")
		var material_count := 0
		for assembly: PrototypeAssembly in [session.assembly, session.opponent_assembly]:
			for material: StandardMaterial3D in assembly.model.materials.values():
				if material.albedo_color == assembly.identity.primary:
					material_count += 1
					check(material.clearcoat_enabled and material.clearcoat >= 0.5 and material.metallic == 0, "pintura com verniz, sem transformar vermelho/azul em metal")
				elif material.albedo_color == assembly.identity.accent:
					check(is_equal_approx(material.metallic, assembly.identity.accent_metallic), "dourado metálico e laranja não metálico preservados")
		check(material_count == 2, "acabamentos independentes para os dois protótipos")
		var asphalt_id: int = session.asphalt.material_override.get_instance_id()
		var original := []
		for record: Dictionary in session.paint_review.records:
			original.append(record.original.duplicate())
		session.set_review(false)
		var restored := true
		for record: Dictionary in session.paint_review.records:
			for property: String in record.original:
				restored = restored and record.object.get(property) == record.original[property]
		check(restored, "comparação restaura valores exatos da etapa 5")
		var count := session.get_child_count()
		for i: int in range(12):
			session.set_review(true)
			session.set_review(false)
		check(session.get_child_count() == count and session.asphalt.material_override.get_instance_id() == asphalt_id, "alternar não cria objetos nem troca o piso")
		var key := InputEventKey.new()
		key.physical_keycode = KEY_L
		key.pressed = true
		session._unhandled_key_input(key)
		check(session.review_enabled, "L alterna apenas a revisão")
		key.echo = true
		session._unhandled_key_input(key)
		check(session.review_enabled, "L ignora repetição")
		paused = true
		session.set_review(false)
		session.set_review(true)
		paused = false
		check(session.review_enabled, "comparação disponível durante pausa")
		await place(session.car, session.player_spawn)
		await place(session.opponent, session.opponent_spawn)
		if visual:
			var mode := "split" if split else "single"
			for take: int in range(3):
				var revised := take == 1
				session.set_review(revised)
				await frames(120)
				if take < 2:
					for view: int in range(3):
						session.cameras.set_view(view)
						if split:
							session.opponent_cameras.set_view(view)
						await frames(25)
						await capture("%s_%s_camera%d" % [mode, "after" if revised else "before", view])
				await measure(mode + "_take%d" % take)
			if not split:
				var index := 24
				var tangent: Vector3 = (session.track.points[index + 1] - session.track.points[index]).normalized()
				await place(session.car, Transform3D(Basis.looking_at(tangent), session.track.points[index] + Vector3.UP * 0.82))
				for revised: bool in [false, true]:
					session.set_review(revised)
					session.cameras.set_view(1)
					await frames(120)
					await capture("bend_" + ("after" if revised else "before"))
			session.set_review(true)
			await place(session.car, session.player_spawn)
			await frames(60)
			await capture(mode + "_restored")
		session.queue_free()
		await frames(5)
	if visual:
		var report := {"failures": failures, "samples": samples, "adapter": RenderingServer.get_video_adapter_name(), "note": "Static A/B/A, not full-race FPS. Before is stage 5, after restores earlier light balance and revises car finish only."}
		var file := FileAccess.open(OUTPUT + "report.json", FileAccess.WRITE)
		file.store_string(JSON.stringify(report, "  "))
		file.close()
		print(JSON.stringify(report))
	print("PAINT_REVIEW_RESULT failures=", failures)
	quit(0 if failures == 0 else 1)
