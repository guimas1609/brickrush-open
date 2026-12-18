extends SceneTree

var stage := "before"
var session: Node3D

func _initialize() -> void:
	call_deferred("run")

func frames(count: int) -> void:
	for i in count:
		await process_frame

func capture(label: String) -> void:
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png("res://build/checklist_review/" + stage + "_" + label + ".png") == OK)
	print("CAPTURE ", stage, "_", label)

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty(): stage = args[0]
	DirAccess.make_dir_recursive_absolute("res://build/checklist_review")
	root.size = Vector2i(1280,720)
	for climate in [2,0,1]:
		session = load("res://scenes/cristo_technic.tscn").instantiate()
		root.add_child(session)
		session.start_session(climate,root.get_node("GameSelection").index_for("p16lego"),-1)
		session.car.driver.automated = true
		for i in 100: await physics_frame
		session.car.freeze = true
		session.cameras.motion_enabled = false
		session.cameras.set_view(1)
		await frames(40)
		await capture("rio_%d_chase" % climate)
		if climate == 2 and stage == "after":
			session.car.freeze = false
			session.car.linear_velocity = -session.car.global_basis.z*24.0
			session.car.driver.throttle = .50
			for i in 90: await physics_frame
			await capture("rio_night_driving")
			session.car.freeze = true
		var camera := Camera3D.new()
		camera.far = 2000
		camera.fov = 58
		session.add_child(camera)
		var index: int = session.track.index_at_distance(45.0)
		var frame: Transform3D = session.track.road_transform(index)
		camera.global_position = frame.origin + frame.basis * Vector3(25,12,24)
		camera.look_at(frame.origin + frame.basis * Vector3(-5,1,-3))
		camera.make_current()
		await frames(40)
		await capture("rio_%d_crowd" % climate)
		session.free()
		await process_frame
	quit()
