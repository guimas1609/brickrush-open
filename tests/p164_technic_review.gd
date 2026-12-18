extends SceneTree
func _initialize(): call_deferred("run")
func frames(n: int):
	for i in range(n): await process_frame
func run():
	root.size=Vector2i(1440,900)
	var phase: String="before" if "--before" in OS.get_cmdline_user_args() else "after"
	var output: String="res://build/p164_technic/"+phase+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
	var studio=load("res://scenes/technic_f1_studio.tscn").instantiate()
	root.add_child(studio)
	studio.set_process_unhandled_input(false)
	if phase=="before":
		studio.remove_child(studio.model)
		studio.model.queue_free()
		var original: PrototypeIdentity=load("res://resources/p164_identity.tres").duplicate()
		original.primary=Color(.64,.025,.055)
		original.model_script=load("res://scripts/technic_f1_model.gd")
		studio.model=original.model_script.new()
		studio.model.identity=original
		studio.add_child(studio.model)
	var camera:=Camera3D.new()
	camera.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
	studio.add_child(camera)
	camera.make_current()
	await frames(10)
	for view in [0,1,2,3]:
		studio.set_view(view)
		camera.projection=studio.camera.projection
		camera.size=studio.camera.size
		camera.transform=studio.camera.transform
		camera.make_current()
		if view in [0,3]:
			camera.projection=Camera3D.PROJECTION_ORTHOGONAL
			camera.size=4.5
			camera.position=Vector3(4,2.4,-6) if view==0 else Vector3(4,2.4,6)
			camera.look_at(Vector3(0,.55,0))
		await frames(50)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(output+"p16_view"+str(view)+".png")
		print("CAPTURE ",phase," view",view," pos=",camera.position," size=",camera.size," projection=",camera.projection)
	camera.projection=Camera3D.PROJECTION_PERSPECTIVE
	camera.fov=38
	camera.position=Vector3(3.2,1.4,-.8)
	camera.look_at(Vector3(.4,.59,-.05))
	await frames(30)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(output+"p16_details.png")
	quit()
