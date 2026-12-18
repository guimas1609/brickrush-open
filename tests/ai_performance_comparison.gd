extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	root.size = Vector2i(1280, 720)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	seed(12345)
	var phase := "after" if "--after" in OS.get_cmdline_user_args() else "before"
	var selection := root.get_node("GameSelection")
	selection.graphics_quality = 2
	selection.selected_mode = "ai"
	selection.selected_map = "rio"
	selection.selected_weather = "sun"
	selection.launched_from_menu = true
	var session: Node = load("res://scenes/cristo_technic.tscn").instantiate()
	root.add_child(session)
	for i in 120: await process_frame
	var grid: Node = session.get_node("AiGrid")
	grid.phase = "countdown"
	grid.countdown = 0.0
	for bot in grid.cars: bot.visible = true
	session.cameras.process_mode = Node.PROCESS_MODE_PAUSABLE
	session.cameras.reset_feedback()
	session.cameras.set_view(1)
	for i in 120: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/ai_performance_" + phase + ".png")
	var times: Array[float] = []
	for i in 360:
		var start := Time.get_ticks_usec()
		await process_frame
		await RenderingServer.frame_post_draw
		times.append(float(Time.get_ticks_usec() - start) / 1000.0)
	times.sort()
	var sum := 0.0
	var slow := 0
	for ms in times:
		sum += ms
		if ms > 33.333: slow += 1
	print("AI_PERFORMANCE ", phase, " mean_ms=", sum / times.size(), " p95_ms=", times[int(times.size() * 0.95)], " p99_ms=", times[int(times.size() * 0.99)], " over_33ms=", slow)
	quit()
