extends SceneTree

const OUTPUT := "res://build/scenery_lab/"
var failures: int = 0
var samples: Array[Dictionary] = []
var sites_reference: Array[Vector3] = []

func _initialize() -> void:
	call_deferred("run")

func frames(count: int) -> void:
	for i: int in range(count):
		await process_frame

func check(ok: bool, text: String) -> void:
	print(("PASS: " if ok else "FAIL: ") + text)
	if not ok:
		failures += 1

func place(car: RacingCar, at: Transform3D) -> void:
	car.freeze = false
	car.reset_to(at)
	for i: int in range(90):
		await physics_frame
	car.freeze = true
	car.reset_physics_interpolation()
	check(car.grounded_wheels >= 2, "carro apoiado para captura")

func capture(label: String) -> void:
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(OUTPUT + label + ".png") == OK, "captura " + label)

func measure(session: Node3D, label: String) -> void:
	await frames(90)
	var start := Time.get_ticks_usec()
	var times: Array[float] = []
	for i: int in range(180):
		var before := Time.get_ticks_usec()
		await process_frame
		times.append((Time.get_ticks_usec() - before) / 1000.0)
	var elapsed := (Time.get_ticks_usec() - start) / 1000000.0
	times.sort()
	samples.append({"case": label, "fps": 180.0 / elapsed, "p95_ms": times[170],
		"frames": 180, "resolution": "1920x1080", "split": session.local_players,
		"draw_calls": Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		"primitives": Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)})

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
		var session: Node3D = load("res://scenes/scenery_lab.tscn").instantiate()
		root.add_child(session)
		session.start_session("C19.1" if split else "P16.1", split)
		session.car.driver.automated = true
		session.opponent.driver.automated = true
		if session.ai:
			session.ai.set_physics_process(false)
		await frames(100)
		session.car.freeze = true
		session.opponent.freeze = true
		var pass_node: Node3D = session.scenery_pass
		print("SCENERY_COUNTS trees=", pass_node.tree_sites.size(), " understory=", pass_node.small_sites.size(), " chunks=", pass_node.chunks.size())
		check(session.scenery_enabled and session.lighting_enabled and session.spray_enabled, "quatro etapas disponíveis sem perder água/luz")
		check(pass_node.tree_sites.size() >= 100 and pass_node.tree_sites.size() <= 288, "quantidade finita de árvores")
		check(pass_node.small_sites.size() > 80, "vegetação baixa atrás das cercas")
		check(pass_node.tree_height_range.y - pass_node.tree_height_range.x > 6.0, "portes variados")
		var safe := true
		for site: Vector3 in pass_node.tree_sites:
			safe = safe and pass_node.road_distance(site) >= 17.5 and not pass_node.protected_site(site)
		for site: Vector3 in pass_node.small_sites:
			safe = safe and pass_node.road_distance(site) >= 14.2 and not pass_node.protected_site(site)
		check(safe, "vegetação não invade pista, escape ou boxes")
		check(pass_node.find_children("*", "CollisionObject3D", true, false).is_empty(), "barreiras e colisões físicas inalteradas")
		check(pass_node.find_children("*", "Light3D", true, false).is_empty() and pass_node.find_children("*", "ReflectionProbe", true, false).is_empty(), "sem novas luzes ou probes")
		var chunks_safe := true
		for chunk: Dictionary in pass_node.chunks:
			chunks_safe = chunks_safe and chunk.trees.multimesh.instance_count <= 4
			chunks_safe = chunks_safe and chunk.trees.layers & (1 << 9) != 0 and chunk.distant.layers & (1 << 9) == 0
		check(chunks_safe, "lotes pequenos; impostores excluídos das capturas")
		if sites_reference.is_empty():
			sites_reference.assign(pass_node.tree_sites)
		else:
			check(sites_reference == pass_node.tree_sites, "distribuição determinística entre os modos")
		var first: Dictionary = pass_node.chunks[0]
		var farthest: Dictionary = first
		for chunk: Dictionary in pass_node.chunks:
			if chunk.center.distance_to(first.center) > farthest.center.distance_to(first.center):
				farthest = chunk
		session.car.position = first.center
		session.opponent.position = farthest.center
		pass_node.build_lods()
		var detailed := 0
		for chunk: Dictionary in pass_node.chunks:
			if chunk.lod == 0:
				detailed += 1
		check(detailed <= 4 and first.lod == 0, "máximo de quatro lotes detalhados; J1 atendido")
		check(farthest.lod == 0 if split else farthest.lod != 0, "LOD considera J2 local e não desperdiça detalhe na IA")
		check(pass_node.viewers().size() == (2 if split else 1), "observadores corretos para o modo")
		var old_hidden := true
		for record: Dictionary in pass_node.previous:
			old_hidden = old_hidden and not record.node.visible and not record.node.is_processing()
		check(old_hidden, "árvores/público antigos suspensos na comparação nova")
		var node_count := pass_node.get_child_count()
		var visual_count := pass_node.find_children("*", "VisualInstance3D", true, false).size()
		var key := InputEventKey.new()
		key.physical_keycode = KEY_T
		key.pressed = true
		session._unhandled_key_input(key)
		check(not session.scenery_enabled and not pass_node.content.visible, "T restaura cenário anterior")
		var restored := true
		for record: Dictionary in pass_node.previous:
			restored = restored and record.node.visible == record.visible and record.node.is_processing() == record.processing
		check(restored, "visibilidade e processamento antigos restaurados")
		key.echo = true
		session._unhandled_key_input(key)
		check(not session.scenery_enabled, "T ignora repetição da tecla")
		paused = true
		session.set_scenery(true)
		paused = false
		check(session.scenery_enabled, "comparação funciona pausada")
		for i: int in range(10):
			session.set_scenery(false)
			session.set_scenery(true)
		check(pass_node.get_child_count() == node_count and pass_node.find_children("*", "VisualInstance3D", true, false).size() == visual_count, "comparação não acumula objetos")
		await place(session.car, session.player_spawn)
		await place(session.opponent, session.opponent_spawn)
		if visual:
			var mode := "split" if split else "single"
			# A/B/A: bracket the new scene with two baseline samples to expose drift.
			for take: int in range(3):
				var enabled := take == 1
				session.set_scenery(enabled)
				await frames(120)
				var version := "after" if enabled else "before"
				if take < 2:
					for view: int in range(3):
						session.cameras.set_view(view)
						if split:
							session.opponent_cameras.set_view(view)
						await frames(20)
						await capture(mode + "_" + version + "_camera%d" % view)
				await measure(session, mode + "_" + version + "_take%d" % take)
			if not split:
				var i := 24
				var tangent: Vector3 = (session.track.points[i + 1] - session.track.points[i]).normalized()
				await place(session.car, Transform3D(Basis.looking_at(tangent), session.track.points[i] + Vector3.UP * 0.82))
				for enabled: bool in [false, true]:
					session.set_scenery(enabled)
					await frames(120)
					for view: int in range(3):
						session.cameras.set_view(view)
						await frames(20)
						await capture("bend_%s_camera%d" % ["after" if enabled else "before", view])
				await place(session.car, Transform3D(Basis.IDENTITY, Vector3(-43, 0.82, -60)))
				session.cameras.set_view(1)
				session.car.freeze = false
				session.car.linear_velocity = Vector3(0, 0, -12)
				for tick: int in range(120):
					await physics_frame
				check(session.car.position.is_finite() and session.track.is_on_circuit(session.car.position), "passagem física estável no cenário novo")
				await capture("moving_after")
				await place(session.car, session.player_spawn)
				await frames(60)
				await capture("restored_after")
		session.queue_free()
		await frames(5)
	if visual:
		var report := {"failures": failures, "samples": samples, "adapter": RenderingServer.get_video_adapter_name(), "note": "Short static A/B/A samples, not full-race FPS."}
		var file := FileAccess.open(OUTPUT + "report.json", FileAccess.WRITE)
		file.store_string(JSON.stringify(report, "  "))
		file.close()
		print(JSON.stringify(report))
	print("SCENERY_LAB_RESULT failures=", failures)
	quit(0 if failures == 0 else 1)
