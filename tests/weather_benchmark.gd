extends SceneTree

const OUTPUT := "res://build/weather/"
var lengths: Array[float] = []
var total := 0.0
var report: Array[Dictionary] = []
var render_view: SubViewport

func _initialize() -> void:
	call_deferred("run")

func frames(count: int) -> void:
	for i: int in range(count):
		await process_frame

func pose_at(session: Node3D, distance: float, side: float = 0) -> Transform3D:
	var d := fposmod(distance,total)
	var index := 0
	while index+1<lengths.size() and lengths[index+1]<d:
		index += 1
	var a: Vector3 = session.track.points[index]
	var b: Vector3 = session.track.points[(index+1)%session.track.points.size()]
	var tangent := (b-a).normalized()
	var at := a.lerp(b,(d-lengths[index])/a.distance_to(b))
	return Transform3D(Basis.looking_at(tangent),at+Vector3.UP*.54+tangent.cross(Vector3.UP)*side)

func move_pair(session: Node3D, distance: float) -> void:
	for i: int in range(2):
		var car: RacingCar = session.car if i==0 else session.opponent
		car.global_transform = pose_at(session,distance-i*9, -1.6 if i==0 else 1.6)
		car.reset_physics_interpolation()
		car.linear_velocity = -car.global_basis.z*18
		car.grounded_wheels = 4
		car.engine_rpm = 10000
		car.engine_load = .6
		for wheel: int in range(4):
			car.wheels[wheel].position.y = car.config.wheel_radius-.54
			car.wheel_rotors[wheel].rotation.x = -distance/car.config.wheel_radius
			var contact: Vector3 = car.global_transform*car.wheel_positions[wheel]
			contact.y = 0
			car.wheel_contacts[wheel] = {"position":contact,"loose":false}

func run() -> void:
	if DisplayServer.get_name()=="headless":
		quit(2)
		return
	root.size = Vector2i(1920,1080)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	# Always render offscreen, even if the test window is covered by the app.
	# Otherwise occluded windows can produce misleading CPU-only FPS samples.
	render_view = SubViewport.new()
	render_view.size = Vector2i(1920,1080)
	render_view.own_world_3d = true
	render_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	render_view.msaa_3d = Viewport.MSAA_2X
	render_view.positional_shadow_atlas_size = 2048
	root.add_child(render_view)
	var display := TextureRect.new()
	display.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	display.texture = render_view.get_texture()
	root.add_child(display)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT))
	var args := OS.get_cmdline_user_args()
	var baseline := "--baseline" in args
	var capture_only := "--capture" in args
	var phase := 3
	for value: String in args:
		if value.begins_with("--stage="):
			phase = int(value.trim_prefix("--stage="))
	var cases: Array[String] = []
	cases.assign(["baseline_single","baseline_split"] if baseline else ["rain_single","rain_split","sun_single","sun_split"])
	for value: String in args:
		if value.begins_with("--case="):
			cases = [value.trim_prefix("--case=")]
	if "--stage-previews" in args:
		cases.assign(["rain_single:1","sun_single:1","rain_single:2","sun_single:2","rain_single:3","sun_single:3"])
	for label: String in cases:
		var case: String = label.split(":")[0]
		if label.contains(":"):
			phase = int(label.split(":")[1])
		var split := case.ends_with("split")
		var session: Node3D = load("res://scenes/modern_duel.tscn" if baseline else "res://scenes/weather_lab.tscn").instantiate()
		if not baseline:
			session.weather_index = 1 if case.begins_with("sun") else 0
			session.visual_stage = phase
		render_view.add_child(session)
		session.start_session("P16.2",split)
		for viewport: SubViewport in session.split_views:
			if viewport.world_3d!=session.get_world_3d():
				push_error("Invalid benchmark: split viewport does not share vehicle world")
				quit(3)
				return
		session.car.driver.automated = true
		session.opponent.driver.automated = true
		if session.ai:
			session.ai.set_physics_process(false)
		session.car.freeze = true
		session.opponent.freeze = true
		lengths.clear()
		total = 0
		for i: int in range(session.track.points.size()):
			lengths.append(total)
			total += session.track.points[i].distance_to(session.track.points[(i+1)%session.track.points.size()])
		# Same points and framing in every generation and climate.
		for point: int in [130,12,48]:
			move_pair(session,lengths[point])
			for view: int in range(3):
				session.cameras.set_view(view)
				session.cameras.reset_feedback()
				if split:
					session.opponent_cameras.set_view(view)
					session.opponent_cameras.reset_feedback()
				await frames(80 if point==130 and view==0 else 24)
				await RenderingServer.frame_post_draw
				var name := "%s_stage%d_point%d_view%d.png" % [case,0 if baseline else phase,point,view]
				render_view.get_texture().get_image().save_png(OUTPUT+name)
				print("WEATHER_CAPTURE ",name)
		if not capture_only:
			for take: int in range(3):
				var start := Time.get_ticks_usec()
				while (Time.get_ticks_usec()-start)<15000000:
					var t := (Time.get_ticks_usec()-start)/1000000.0
					move_pair(session,t*18)
					await process_frame
				var samples: Array[float] = []
				var calls := 0.0
				var triangles := 0.0
				var memory := 0.0
				start = Time.get_ticks_usec()
				var previous := start
				var previous_view := -1
				while true:
					var now := Time.get_ticks_usec()
					var time := (now-start)/1000000.0
					if time>=60:
						break
					var view := mini(2,int(time/20))
					if view!=previous_view:
						session.cameras.set_view(view)
						if split:
							session.opponent_cameras.set_view(view)
						previous_view = view
					move_pair(session,time*18)
					await process_frame
					now = Time.get_ticks_usec()
					samples.append((now-previous)/1000.0)
					previous = now
					calls += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
					triangles += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
					memory = maxf(memory,Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED))
				var sum := 0.0
				for ms: float in samples:
					sum += ms
				samples.sort()
				var count := samples.size()
				if triangles/count<10000:
					push_error("Invalid benchmark: no game geometry rendered")
					quit(3)
					return
				var row := {"case":case,"take":take,"seconds":sum/1000,"frames":count,"fps":count/(sum/1000),
					"p95_ms":samples[int(count*.95)],"p99_ms":samples[int(count*.99)],
					"draw_calls_mean":calls/count,"primitives_mean":triangles/count,"video_memory_peak_bytes":memory}
				report.append(row)
				print("WEATHER_BENCH ",JSON.stringify(row))
				var file := FileAccess.open(OUTPUT+case+"_benchmark.json",FileAccess.WRITE)
				file.store_string(JSON.stringify({"adapter":RenderingServer.get_video_adapter_name(),"resolution":"1920x1080","samples":report,
						"revision":"baseline-inherited" if baseline else "weather-six-slots-256-revised-budget",
					"protocol":"Always-rendered offscreen 1080p viewport, deterministic grounded frozen-body route at 18 m/s; 15s warm-up + 60s measurement, 3 takes, three cameras. Not a physics lap or full-system VRAM measurement."},"  "))
		session.queue_free()
		await frames(8)
	print("WEATHER_BENCHMARK_COMPLETE")
	quit()
