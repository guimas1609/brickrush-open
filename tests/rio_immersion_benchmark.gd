extends SceneTree
func _initialize(): call_deferred("run")
func frames(n: int):
	for i in range(n): await process_frame
func run():
	var args:=OS.get_cmdline_user_args()
	var phase: String="before" if "--before" in args else "after"
	var duo: bool="--duo" in args
	var rainy: bool="--rain" in args
	var output: String="res://build/rio_immersion/"+phase+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
	root.size=Vector2i(1280,720)
	var session=load("res://scenes/cristo_technic.tscn").instantiate()
	root.add_child(session)
	session.start_session(1 if rainy else 0,0,1 if duo else -1)
	for i in range(150): await physics_frame
	session.car.freeze=true
	session.car.driver.automated=true
	if duo:
		session.duo.car.freeze=true
		session.duo.car.driver.automated=true
	await frames(120)
	var times: Array[float]=[]
	var count: int=session.track.points.size()*3
	var begun:=Time.get_ticks_usec()
	for i in range(count):
		var index: int=i/3
		var next: int=(index+1)%session.track.points.size()
		var pose: Transform3D=session.track.road_transform(index).interpolate_with(session.track.road_transform(next),(i%3)/3.0)
		session.car.global_transform=pose
		session.car.linear_velocity=-pose.basis.z*30
		session.car.reset_physics_interpolation()
		if duo:
			var second_pose: Transform3D=session.track.road_transform((index+9)%session.track.points.size())
			session.duo.car.global_transform=second_pose
			session.duo.car.linear_velocity=-second_pose.basis.z*23
			session.duo.car.reset_physics_interpolation()
		var start:=Time.get_ticks_usec()
		await process_frame
		await RenderingServer.frame_post_draw
		times.append((Time.get_ticks_usec()-start)/1000.0)
		if i in [300,990,1500,2100]:
			root.get_texture().get_image().save_png(output+"lap_%s_%s_%d.png" % ["duo" if duo else "solo","rain" if rainy else "sun",i])
	var wall: float=(Time.get_ticks_usec()-begun)/1000000.0
	var mean:=0.0
	var slow:=0
	for value in times:
		mean+=value
		if value>33.333: slow+=1
	mean/=times.size()
	times.sort()
	var report: Dictionary={"phase":phase,"duo":duo,"rainy":rainy,"resolution":[1280,720],"frames":count,"route_m":session.track.length_m,"mean_frame_ms":mean,"mean_fps":1000.0/mean,"p95_frame_ms":times[int(times.size()*.95)],"p99_frame_ms":times[int(times.size()*.99)],"frames_over_33ms":slow,"wall_seconds":wall,"method":"deterministic rendered route replay; frozen physics; fixed-fps60; frame submission wall time; screenshot stalls excluded from per-frame samples"}
	FileAccess.open(output+"benchmark_%s_%s.json" % ["duo" if duo else "solo","rain" if rainy else "sun"],FileAccess.WRITE).store_string(JSON.stringify(report,"  "))
	print("BENCHMARK ",JSON.stringify(report))
	session.queue_free()
	await process_frame
	quit()
