extends SceneTree
func _initialize(): call_deferred("run")
func frames(n: int):
	for i in range(n): await process_frame
func run():
	root.size=Vector2i(1440,900)
	var c19: bool="--c19" in OS.get_cmdline_user_args()
	var before: bool="--before" in OS.get_cmdline_user_args()
	var original: bool="--original" in OS.get_cmdline_user_args()
	var folder: String="res://build/p16lego/"+("before" if before else ("original" if original else "after"))
	if "--refine" in OS.get_cmdline_user_args(): folder="res://build/p16lego/"+("refine_original" if original else "refine_after")
	if c19: folder="res://build/c19lego"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	var session=load("res://scenes/cristo_technic.tscn").instantiate()
	root.add_child(session)
	session.start_session(1 if "--rain" in OS.get_cmdline_user_args() else 0,5 if c19 else (0 if before or original else 4))
	session.car.driver.automated=true
	for i in range(120): await physics_frame
	session.car.freeze=true
	session.car.linear_velocity=Vector3.ZERO
	session.car.global_transform=session.track.road_transform(0)
	session.car.reset_physics_interpolation()
	session.last_safe_index=0
	session.recovery_cooldown=1000
	session.motion_effects[0].preset=2
	var camera:=Camera3D.new()
	camera.fov=48
	camera.far=2500
	camera.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
	session.add_child(camera)
	for shot in ["cockpit","front","rear","driver"]:
		if shot=="cockpit": session.cameras.set_view(0)
		else:
			session.cameras.set_view(1)
			var at: Vector3
			var target: Vector3
			if shot=="front":
				at=Vector3(3.3,1.65,-4.8)
				target=Vector3(0,-.10,-.3)
			elif shot=="rear":
				at=Vector3(-3.4,1.8,4.6)
				target=Vector3(0,-.10,.3)
			else:
				at=Vector3(1.1,1.0,-1.0)
				target=Vector3(0,-.04,0)
			camera.position=session.car.to_global(at)
			camera.look_at(session.car.to_global(target),session.car.global_basis.y)
			camera.make_current()
		await frames(60)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(folder+"/"+("rain_" if session.weather_index else "sun_")+shot+".png")
	quit()

