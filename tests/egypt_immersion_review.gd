extends SceneTree

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var args := OS.get_cmdline_user_args()
	var stage := args[0] if args.size()>0 else "after"
	var weather := args[1] if args.size()>1 else "sunset"
	var selection := root.get_node("GameSelection")
	selection.selected_weather=weather
	selection.selected_car=3
	selection.launched_from_menu=true
	root.size=Vector2i(1440,900)
	DirAccess.make_dir_recursive_absolute("res://build/egypt_immersion")
	var session: Node3D=load("res://scenes/egypt_pyramids.tscn").instantiate()
	root.add_child(session)
	session.car.driver.automated=true
	for i in 85: await physics_frame
	session.car.freeze=true
	for canvas: CanvasLayer in session.find_children("*","CanvasLayer",true,false): canvas.hide()
	var camera := Camera3D.new()
	camera.fov=66; camera.far=7500
	session.add_child(camera); camera.make_current()
	var shots := [
		["sphinx",Vector3(237,5,-138),Vector3(163,10,-109)],
		["pyramids",Vector3(67,3,156),Vector3(-100,24,40)],
		["bridge",Vector3(0,0,0),Vector3(0,0,0)],
		["horizon",Vector3(180,4,20),Vector3(850,25,140)],
		["oasis",Vector3(118,7,-35),Vector3(56,1,-70)]
	]
	var bridge := session.get_tree().get_first_node_in_group("egypt_stone_bridge") as Node3D
	shots[2][1]=bridge.to_global(Vector3(9,6.5,34))
	shots[2][2]=bridge.to_global(Vector3(0,6,0))
	var car_frame: Transform3D=session.track.spawn_transform()
	shots.append(["car_shadow",car_frame*Vector3(7,2.7,6),car_frame*Vector3(0,.4,0)])
	for shot in shots:
		camera.global_position=shot[1]; camera.look_at(shot[2])
		for i in 25: await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://build/egypt_immersion/%s_%s_%s.png"%[stage,weather,shot[0]])
	print("IMMERSION_CAPTURE_OK ",stage," ",weather)
	quit()
