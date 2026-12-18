extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var benchmark := "--benchmark" in OS.get_cmdline_user_args()
	root.size = Vector2i(1280,720)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	# A fixed render target avoids Windows DPI/window-decoration resizing.
	var viewport := SubViewport.new()
	viewport.size = Vector2i(1920,1080) if benchmark else Vector2i(1600,900)
	viewport.own_world_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var preview := TextureRect.new()
	preview.texture = viewport.get_texture()
	preview.size = Vector2(1280,720)
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	root.add_child(preview)
	var session: Node3D = load("res://scenes/reference_stage.tscn").instantiate()
	viewport.add_child(session)
	session.car.driver.automated = true
	session.intro_seconds = 20.0
	var exterior := "--exterior" in OS.get_cmdline_user_args()
	var chase_view := "--chase" in OS.get_cmdline_user_args()
	var baseline_framing := "--baseline-framing" in OS.get_cmdline_user_args()
	if baseline_framing:
		session.cameras.chase_offset = Vector3(0,1.65,4.90)
		session.cameras.chase_target = Vector3(0,0.35,-0.60)
		session.cameras.chase_base_fov = 54.0
	if exterior:
		var inspection := Camera3D.new()
		viewport.add_child(inspection)
		inspection.global_position = session.car.global_position + Vector3(4.0,2.7,-5.4)
		inspection.look_at(session.car.global_position + Vector3(0,0.1,0))
		inspection.fov = 48.0
		inspection.make_current()
	var start := Time.get_ticks_msec()
	while Time.get_ticks_msec()-start < 4000:
		await process_frame
	if not exterior:
		session.cameras.cockpit_active = not chase_view
		if chase_view:
			session.cameras.chase.make_current()
		else:
			session.cameras.cockpit.make_current()
	var frames: Array[float] = []
	start = Time.get_ticks_usec()
	while Time.get_ticks_usec()-start < 5000000:
		var before := Time.get_ticks_usec()
		await process_frame
		frames.append(float(Time.get_ticks_usec()-before)/1000.0)
	var seconds := float(Time.get_ticks_usec()-start)/1000000.0
	if chase_view:
		session.cameras.cockpit_active = false
		session.cameras.chase.make_current()
		await create_timer(0.1).timeout
		print("Capture camera: ",viewport.get_camera_3d())
	frames.sort()
	var report := {"resolution":str(viewport.get_texture().get_size()),"renderer":RenderingServer.get_current_rendering_method(),"seconds":seconds,"average_fps":float(frames.size())/seconds,"p95_ms":frames[int(float(frames.size()-1)*0.95)],"camera":"exterior" if exterior else ("chase" if chase_view else "cockpit"),"baseline_framing":baseline_framing}
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build"))
	var capture := "res://build/car_exterior.png" if exterior else ("res://build/car_chase.png" if chase_view else "res://build/reference_stage.png")
	viewport.get_texture().get_image().save_png(capture)
	var report_path := "res://build/reference_report.json" if benchmark else "res://build/reference_preview_report.json"
	var file := FileAccess.open(report_path,FileAccess.WRITE)
	file.store_string(JSON.stringify(report,"  "))
	file.close()
	print(JSON.stringify(report))
	session.queue_free()
	await process_frame
	await create_timer(0.1).timeout
	preview.texture = null
	preview.queue_free()
	viewport.queue_free()
	await process_frame
	await create_timer(0.1).timeout
	quit()
