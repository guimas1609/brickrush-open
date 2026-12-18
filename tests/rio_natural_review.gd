extends SceneTree
func _initialize(): call_deferred("run")
func frames(n: int):
	for i in range(n): await process_frame
func run():
	root.size=Vector2i(1280,720)
	var folder="res://build/rio_natural/"+("before" if "--before" in OS.get_cmdline_user_args() else "after")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--stage="): folder="res://build/rio_etapas/"+arg.trim_prefix("--stage=")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	for climate in [0,1]:
		var session=load("res://scenes/cristo_technic.tscn").instantiate()
		root.add_child(session)
		session.start_session(climate,0)
		session.car.driver.automated=true
		for i in range(120): await physics_frame
		session.car.freeze=true
		session.car.linear_velocity=Vector3.ZERO
		session.motion_effects[0].preset=2
		var camera:=Camera3D.new()
		session.add_child(camera)
		camera.far=3500
		camera.fov=64
		for shot in ["landscape","coast","chase","cockpit"]:
			if shot=="landscape":
				camera.position=Vector3(-180,162,-220)
				camera.look_at(Vector3(30,45,150))
				camera.make_current()
			elif shot=="coast":
				camera.position=Vector3(-105,103,60)
				camera.look_at(Vector3(30,0,260))
				camera.make_current()
			else:
				session.car.global_transform=session.track.road_transform(50)
				session.car.reset_physics_interpolation()
				session.last_safe_index=50
				session.recovery_cooldown=100.0
				session.cameras.set_view(1 if shot=="chase" else 0)
			await frames(45)
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(folder+"/"+("rain" if climate else "sun")+"_"+shot+".png")
		session.queue_free()
		await frames(3)
	quit()

