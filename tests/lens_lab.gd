extends SceneTree

const OUTPUT := "res://build/lens_lab/"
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

func active(lens: CanvasLayer) -> int:
	var result := 0
	for drop: Dictionary in lens.drops:
		if drop.life > 0:
			result += 1
	return result

func seed_visible(lens: CanvasLayer) -> void:
	lens.clear_drops()
	for i: int in range(12):
		lens.spawn_drop()
	for drop: Dictionary in lens.drops:
		if drop.life > 0:
			drop.age = 0.3
	lens._process(0.016)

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
	samples.append({"case": label, "fps": 180000000.0 / (Time.get_ticks_usec() - start), "p95_ms": times[170], "frames": 180, "resolution": "1920x1080"})

func run() -> void:
	var visual := "--visual" in OS.get_cmdline_user_args()
	if visual:
		root.size = Vector2i(1920, 1080)
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT))
	for split: bool in [false, true]:
		var session: Node3D = load("res://scenes/lens_lab.tscn").instantiate()
		root.add_child(session)
		session.start_session("C19.1" if split else "P16.1", split)
		session.car.driver.automated = true
		session.opponent.driver.automated = true
		if session.ai:
			session.ai.set_physics_process(false)
		for tick: int in range(90):
			await physics_frame
		session.car.freeze = true
		session.opponent.freeze = true
		for lens: CanvasLayer in session.lenses:
			lens.set_process(false)
		var lens: CanvasLayer = session.lenses[0]
		check(session.lenses.size() == (2 if split else 1), "uma lente por jogador humano, não por IA")
		check(lens.get_viewport() == (session.split_views[0] if split else root), "lente no viewport correto")
		check(lens.drops.size() == 16 and lens.layer == -1, "pool limitado e efeito anterior ao HUD")
		check(session.scenery_enabled and session.spray_enabled and session.lighting_enabled, "etapas anteriores preservadas")
		lens.clear_drops()
		for i: int in range(100):
			lens.spawn_drop()
		check(active(lens) == 16 and lens.get_child_count() == 16, "saturação não cria objetos")
		var safe := true
		for drop: Dictionary in lens.drops:
			safe = safe and not lens.protected_center(drop.uv) and drop.radius <= 0.011
		check(safe, "gotas pequenas fora do centro protegido")
		var first_age: float = lens.drops[0].age
		lens.set_process(true)
		paused = true
		await frames(4)
		check(lens.drops[0].age == first_age and not lens.can_process(), "pausa congela animação")
		paused = false
		lens.set_process(false)
		lens.wetness = 0
		check(lens.rate() == 0, "seco não cria gotas")
		lens.wetness = 0.75
		session.car.linear_velocity = Vector3.ZERO
		var still_rate: float = lens.rate()
		session.car.linear_velocity = Vector3(0, 0, -30)
		check(lens.rate() > still_rate and still_rate > 0, "chuva leve parado, intensidade cresce com velocidade")
		var original_pose: Transform3D = session.opponent.global_transform
		session.opponent.global_position = session.car.global_position - session.car.global_basis.z * 10.0
		session.opponent.linear_velocity = -session.car.global_basis.z * 20.0
		session.opponent.grounded_wheels = 4
		var following_rate: float = lens.rate()
		lens.spray_active = false
		check(following_rate > lens.rate(), "seguir outro carro acrescenta água; G remove essa contribuição")
		lens.spray_active = true
		session.opponent.global_transform = original_pose
		session.opponent.linear_velocity = Vector3.ZERO
		var old_y: float = lens.drops[0].uv.y
		lens._process(0.1)
		check(lens.drops[0].uv.y < old_y, "vento desloca gotas em velocidade")
		lens._process(6.0)
		check(active(lens) == 0, "gotas expiram sem acumulação")
		seed_visible(lens)
		session.car.repositioned.emit()
		check(active(lens) == 0, "restauração limpa lente do veículo")
		if split:
			var second: CanvasLayer = session.lenses[1]
			check(second.get_viewport() == session.split_views[1], "J2 usa viewport separado")
			check(lens.drops[0].rect.material != second.drops[0].rect.material, "materiais independentes")
			seed_visible(lens)
			seed_visible(second)
			session.car.repositioned.emit()
			check(active(lens) == 0 and active(second) > 0, "restaurar J1 preserva gotas de J2")
			var clean := InputEventKey.new()
			clean.physical_keycode = KEY_DELETE
			clean.pressed = true
			seed_visible(lens)
			session._unhandled_key_input(clean)
			check(active(lens) > 0 and active(second) == 0, "Delete limpa somente J2")
		var key := InputEventKey.new()
		key.physical_keycode = KEY_K
		key.pressed = true
		session._unhandled_key_input(key)
		check(not session.lens_enabled and active(lens) == 0, "K desliga e limpa")
		key.echo = true
		session._unhandled_key_input(key)
		check(not session.lens_enabled, "repetição não alterna")
		session.set_lens(true)
		for fx: CanvasLayer in session.lenses:
			fx.set_process(false)
		seed_visible(lens)
		key.physical_keycode = KEY_J
		key.echo = false
		session._unhandled_key_input(key)
		check(active(lens) == 0, "J limpa J1")
		session.car.linear_velocity = Vector3.ZERO
		if visual:
			var mode := "split" if split else "single"
			for view: int in range(3):
				session.cameras.set_view(view)
				if split:
					session.opponent_cameras.set_view(view)
				await frames(30)
				for enabled: bool in [false, true]:
					session.set_lens(enabled)
					for fx: CanvasLayer in session.lenses:
						fx.set_process(false)
						if enabled:
							seed_visible(fx)
					await frames(3)
					await capture("%s_%s_camera%d" % [mode, "after" if enabled else "before", view])
			for take: int in range(3):
				session.set_lens(take == 1)
				for fx: CanvasLayer in session.lenses:
					fx.set_process(false)
					if take == 1:
						seed_visible(fx)
				await measure(mode + "_take%d" % take)
		var old_lenses: Array = session.lenses.duplicate()
		session.queue_free()
		await frames(5)
		check(not is_instance_valid(old_lenses[0]), "lente removida ao sair da sessão")
	if visual:
		var report := {"failures": failures, "samples": samples, "adapter": RenderingServer.get_video_adapter_name(), "note": "Static A/B/A; screenshots seeded at 12 drops for comparison, not natural rainfall timing."}
		var file := FileAccess.open(OUTPUT + "report.json", FileAccess.WRITE)
		file.store_string(JSON.stringify(report, "  "))
		file.close()
		print(JSON.stringify(report))
	print("LENS_LAB_RESULT failures=", failures)
	quit(0 if failures == 0 else 1)
