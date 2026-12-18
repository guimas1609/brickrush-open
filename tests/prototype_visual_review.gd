extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func frames(count: int) -> void:
	for i: int in range(count):
		await process_frame

func run() -> void:
	root.set_flag(Window.FLAG_BORDERLESS,true)
	root.position = Vector2i.ZERO
	root.size = Vector2i(1920,1080)
	var args := OS.get_cmdline_user_args()
	var baseline := "--baseline" in args
	if baseline and FileAccess.file_exists("res://build/prototype_review/before/metrics.json"):
		push_error("A referência anterior já existe; captura preservada para comparação.")
		quit(2)
		return
	var single := "--single" in args or baseline
	var split := "--split" in args
	var label := "before" if baseline else ("after_single" if single else ("after_split" if split else "after_dual"))
	var scene := "res://scenes/p161_track.tscn" if single else "res://scenes/prototype_duel.tscn"
	var session: Node3D = load(scene).instantiate()
	root.add_child(session)
	if not single:
		session.start_session("C19.1" if "--c19" in args else "P16.1",split)
	await frames(60)
	var car: RacingCar = session.car
	car.driver.automated = true
	car.freeze = true
	if not single:
		session.opponent.freeze = true
		if session.ai:
			session.ai.set_physics_process(false)
	session.cameras.set_view(1)
	if not single:
		session.opponent.reset_to(Transform3D(car.basis,car.position+car.basis*Vector3(2.8,0,-2)))
		if split:
			session.opponent_cameras.set_view(1)
	await frames(45)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/prototype_review/"+label))
	var metrics: Dictionary = {"label":label,"size":root.size,"renderer":RenderingServer.get_current_rendering_method()}
	var timings: Array[float] = []
	var last := Time.get_ticks_usec()
	for i: int in range(180):
		await process_frame
		var now := Time.get_ticks_usec()
		timings.append((now-last)/1000.0)
		last = now
	timings.sort()
	metrics.median_frame_ms = timings[timings.size()/2]
	metrics.p95_frame_ms = timings[int(timings.size()*0.95)]
	metrics.approx_fps = 1000.0/float(metrics.median_frame_ms)
	metrics.draw_calls = Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	metrics.primitives = Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
	metrics.nodes = Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
	for index: int in [0,36,100]:
		var tangent: Vector3 = (session.track.points[(index+1)%session.track.points.size()]-session.track.points[index]).normalized()
		car.reset_to(Transform3D(Basis.looking_at(tangent),session.track.points[index]+Vector3.UP*0.82))
		await frames(50)
		if not single:
			session.opponent.reset_to(Transform3D(car.basis,car.position+car.basis*Vector3(3.2,0,-3)))
			await frames(8)
		for view: int in range(3):
			session.cameras.set_view(view)
			if split:
				session.opponent_cameras.set_view(view)
			await frames(8)
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://build/prototype_review/%s/point_%d_camera_%d.png" % [label,index,view])
	var file := FileAccess.open("res://build/prototype_review/"+label+"/metrics.json",FileAccess.WRITE)
	file.store_string(JSON.stringify(metrics,"  "))
	print("VISUAL_REVIEW ",JSON.stringify(metrics))
	session.queue_free()
	await process_frame
	quit()
