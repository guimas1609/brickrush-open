extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Este teste exige renderização com janela.")
		quit(1)
		return
	root.size = Vector2i(1920, 1080)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var session: Node3D = load("res://scenes/main.tscn").instantiate()
	root.add_child(session)
	session.car.driver.automated = true
	var warmup_start := Time.get_ticks_msec()
	while Time.get_ticks_msec() - warmup_start < 2000:
		await process_frame
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build"))
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/circuit_chase.png")
	var start := Time.get_ticks_usec()
	var frame_times: Array[float] = []
	while Time.get_ticks_usec() - start < 5000000:
		var before := Time.get_ticks_usec()
		await process_frame
		frame_times.append(float(Time.get_ticks_usec() - before) / 1000.0)
	var seconds := float(Time.get_ticks_usec() - start) / 1000000.0
	frame_times.sort()
	var report := {"resolution": "1920x1080", "camera": "chase at start/finish", "frames": frame_times.size(), "sample_seconds": seconds,
		"average_fps": float(frame_times.size()) / seconds, "p95_frame_ms": frame_times[int(float(frame_times.size() - 1) * 0.95)],
		"draw_calls": Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		"physics_ms": Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0,
		"renderer": RenderingServer.get_video_adapter_name()}
	var file := FileAccess.open("res://build/circuit_report.json", FileAccess.WRITE)
	file.store_string(JSON.stringify(report, "  "))
	file.close()
	print(JSON.stringify(report))
	session.cameras.cockpit.make_current()
	for i: int in range(10):
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/circuit_cockpit.png")
	session.queue_free()
	await process_frame
	await create_timer(0.05).timeout
	quit(0)
