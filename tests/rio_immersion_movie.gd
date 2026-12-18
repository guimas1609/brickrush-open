extends SceneTree
func _initialize(): call_deferred("run")
func run():
	root.size=Vector2i(1280,720)
	var session=load("res://scenes/cristo_technic.tscn").instantiate()
	root.add_child(session)
	session.start_session(0,0,1)
	for i in range(120): await physics_frame
	session.car.freeze=true
	session.duo.car.freeze=true
	session.car.driver.automated=true
	session.duo.car.driver.automated=true
	var distance: float=session.track.distances[session.track.spiral_entry]-180
	var second_distance: float=distance-12
	for frame in range(720):
		var t:=frame/60.0
		var speed: float=lerpf(14,42,smoothstep(0,5,t))
		distance+=speed/60.0
		second_distance+=speed*.73/60.0
		for player in range(2):
			var car: RacingCar=session.car if player==0 else session.duo.car
			var at: float=distance if player==0 else second_distance
			var index: int=session.track.index_at_distance(at)
			var pose: Transform3D=session.track.road_transform(index)
			pose.origin+=session.track.road_sides[index]*(-1.7 if player==0 else 1.7)
			car.global_transform=pose
			car.reset_physics_interpolation()
			car.linear_velocity=-pose.basis.z*speed*(1.0 if player==0 else .73)
			car._update_engine(car.linear_velocity.length(),.85,1.0/60)
			var cameras: RacingCameras=session.cameras if player==0 else session.duo.cameras
			if frame in [0,180,360,540]: cameras.set_view([0,1,2,0][frame/180])
		await process_frame
	print("RIO_MOVIE complete: deterministic visual replay, 12 seconds, two views, three cameras")
	session.queue_free()
	await process_frame
	quit()
