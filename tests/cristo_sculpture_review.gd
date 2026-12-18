extends SceneTree
func _initialize(): call_deferred("run")
func frames(n: int):
	for i in range(n): await process_frame
func run():
	root.size=Vector2i(1280,900)
	var folder="res://build/cristo_external/after"
	if "--rain" in OS.get_cmdline_user_args(): folder+="_rain"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	var session=load("res://scenes/cristo_technic.tscn").instantiate()
	root.add_child(session)
	session.start_session(1 if "--rain" in OS.get_cmdline_user_args() else 0,0)
	for action in InputMap.get_actions():
		InputMap.action_erase_events(action)
		Input.action_release(action)
	session.car.driver.automated=true
	session.cameras.set_process_input(false)
	for i in range(120): await physics_frame
	paused=false
	session.car.freeze=true
	session.car.linear_velocity=Vector3.ZERO
	session.motion_effects[0].preset=2
	var camera:=Camera3D.new()
	session.add_child(camera)
	camera.far=2500
	camera.fov=46
	camera.make_current()
	for shot in ["front","three_quarter","face","cockpit"]:
		if shot=="front":
			camera.position=Vector3(0,109,-102)
			camera.look_at(Vector3(0,103,0))
		elif shot=="three_quarter":
			camera.position=Vector3(-62,123,-88)
			camera.look_at(Vector3(0,104,0))
		elif shot=="face":
			camera.position=Vector3(-10,123,-23)
			camera.look_at(Vector3(0,121,0))
		else:
			var best:=0
			var cost:=INF
			var space: PhysicsDirectSpaceState3D=session.get_world_3d().direct_space_state
			for i in range(session.track.points.size()):
				var point: Vector3=session.track.points[i]
				if point.z> -20: continue
				var pose: Transform3D=session.track.road_transform(i)
				var eye: Vector3=pose*session.cameras.eye_position
				var ray:=PhysicsRayQueryParameters3D.create(eye,Vector3(0,119,-1),1)
				ray.exclude=[session.car.get_rid()]
				if not space.intersect_ray(ray).is_empty(): continue
				var local_target: Vector3=pose.basis.inverse()*(Vector3(0,114,0)-eye)
				if absf(atan2(-local_target.x,-local_target.z))>1.7: continue
				var score:=point.distance_to(Vector3(-65,88,-55))
				if score<cost:
					cost=score
					best=i
			session.car.global_transform=session.track.road_transform(best)
			session.car.reset_requested=false
			session.car.reset_physics_interpolation()
			session.last_safe_index=best
			session.recovery_cooldown=10.0
			session.car.freeze=true
			session.cameras.set_view(0)
			# Use the existing cockpit look control to face the monument from the road.
			var target_local: Vector3=session.car.global_basis.inverse()*(Vector3(0,114,0)-session.car.global_position)
			session.cameras.mouse_look=Vector2(atan2(-target_local.x,-target_local.z),atan2(target_local.y,Vector2(target_local.x,target_local.z).length())).clamp(-session.cameras.LOOK_LIMIT,session.cameras.LOOK_LIMIT)
		await frames(45)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(folder+"/"+shot+".png")
	paused=true
	await frames(3)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(folder+"/credits.png")
	paused=false
	session.queue_free()
	await frames(2)
	quit()
