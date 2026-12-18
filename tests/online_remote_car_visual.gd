extends SceneTree

func _initialize() -> void: call_deferred("run")

func run() -> void:
	root.size=Vector2i(1280,720)
	var selection=root.get_node("GameSelection")
	selection.selected_mode="ai"; selection.selected_map="rio"; selection.selected_weather="sun"; selection.selected_car=selection.index_for("p16lego"); selection.launched_from_menu=true
	var session=load("res://scenes/cristo_technic.tscn").instantiate(); root.add_child(session)
	for i in 90: await process_frame
	var grid=session.get_node("AiGrid"); grid.phase="racing"; grid.intro_camera.current=false
	for bot in grid.cars: bot.visible=false
	session.cameras.process_mode=Node.PROCESS_MODE_PAUSABLE; session.cameras.set_view(1)
	var remote=load("res://scripts/online_remote_car.gd").new(); remote.pilot_name="PILOTO ONLINE"; session.add_child(remote)
	var target: Vector3=session.car.global_position-session.car.global_basis.z*14.0+session.car.global_basis.x*2.0
	var q: Quaternion=session.car.global_basis.get_rotation_quaternion()
	remote.apply_pose({"seq":1,"position":[target.x,target.y,target.z],"rotation":[q.x,q.y,q.z,q.w]})
	for i in 30: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/online_remote_car_current.png")
	print("REMOTE_CAR_VISUAL_OK")
	quit()
