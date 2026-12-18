extends SceneTree

var session: Node3D
var viewport: SubViewport
var samples: Array[float] = []
var measuring: bool = false
var last_frame: int
var seconds: float = 0
var done: bool = false

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	viewport = SubViewport.new()
	viewport.size = Vector2i(1920,1080)
	viewport.own_world_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var preview := TextureRect.new()
	preview.texture = viewport.get_texture()
	preview.size = Vector2(1280,720)
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	root.add_child(preview)
	session = load("res://scenes/reference_stage.tscn").instantiate()
	viewport.add_child(session)
	session.car.driver.automated = true
	session.intro_seconds = 20
	var prefix := "before" if "--before" in OS.get_cmdline_user_args() else "after"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/environment"))
	for index: int in [0,60,120]:
		var spawn: Transform3D = session.track.spawn_transform()
		if index>0:
			var direction: Vector3 = (session.track.points[(index+1)%session.track.points.size()]-session.track.points[index]).normalized()
			spawn = Transform3D(Basis.looking_at(direction),session.track.points[index]+Vector3.UP*0.82)
		session.car.reset_to(spawn)
		await create_timer(1.0).timeout
		for internal: bool in [true,false]:
			session.cameras.cockpit_active = internal
			var camera: Camera3D = session.cameras.cockpit if internal else session.cameras.chase
			camera.make_current()
			await create_timer(0.3).timeout
			await RenderingServer.frame_post_draw
			viewport.get_texture().get_image().save_png("res://build/environment/%s_%d_%s.png" % [prefix,index,"cockpit" if internal else "chase"])
	print("Six environment captures saved: ",prefix)
	if "--lap" in OS.get_cmdline_user_args():
		session.car.reset_to(session.track.spawn_transform())
		session.lap = 0
		session.cameras.cockpit_active = false
		session.cameras.chase.make_current()
		physics_frame.connect(_drive)
		last_frame = Time.get_ticks_usec()
		process_frame.connect(_sample)
		return
	await _finish(0)

func _sample() -> void:
	var now := Time.get_ticks_usec()
	if measuring:
		samples.append(float(now-last_frame)/1000.0)
	last_frame = now

func _drive() -> void:
	if done:
		return
	seconds += 1.0/120.0
	var car: RacingCar = session.car
	var nearest := 0
	var best := INF
	var points: PackedVector3Array = session.track.points
	for i: int in range(points.size()):
		var distance := car.position.distance_squared_to(points[i])
		if distance<best:
			best = distance
			nearest = i
	var local: Vector3 = car.global_basis.inverse()*(points[(nearest+3)%points.size()]-car.position)
	car.driver.steering = clampf(atan2(-local.x,-local.z)*4.0,-1,1)
	var speed := car.linear_velocity.length()
	car.driver.throttle = clampf((15-speed)*0.3,0,0.7)
	car.driver.brake = clampf((speed-16)*0.3,0,1)
	if session.lap>=1 and not measuring:
		measuring = true
		print("Warmup lap complete; measuring one full lap at 1080p")
	if session.lap>=2:
		done = true
		measuring = false
		samples.sort()
		var total := 0.0
		for ms: float in samples:
			total += ms
		var fps := float(samples.size())*1000.0/total
		var p95 := samples[int((samples.size()-1)*0.95)]
		var report := {"resolution":"1920x1080","fps":fps,"p95_ms":p95,"frames":samples.size(),"measured_seconds":total/1000.0,"warmup":"one full lap","passed":fps>=60 and p95<=20}
		var file := FileAccess.open("res://build/environment/lap_report.json",FileAccess.WRITE)
		file.store_string(JSON.stringify(report,"  "))
		file.close()
		print(JSON.stringify(report))
		call_deferred("_finish",0 if report.passed else 1)
	elif seconds>160 or car.position.y< -2:
		done = true
		push_error("Environment lap did not complete")
		call_deferred("_finish",1)

func _finish(code: int) -> void:
	session.queue_free()
	await process_frame
	await create_timer(0.15).timeout
	viewport.queue_free()
	await process_frame
	quit(code)
