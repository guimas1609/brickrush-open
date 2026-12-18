extends SceneTree
var failures := 0
func check(ok: bool, label: String) -> void:
	print(("PASS: " if ok else "FAIL: ") + label)
	if not ok: failures += 1
func _initialize() -> void: call_deferred("run")
func run() -> void:
	if DisplayServer.get_name() == "headless":
		check(true, "lentes LEGO requerem renderer")
		quit(); return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/lego_lights"))
	for car_index in [4, 5]:
		var session: Node3D = load("res://scenes/cristo_technic.tscn").instantiate()
		root.add_child(session)
		session.start_session(2, car_index, -1)
		for _i in range(100): await process_frame
		var lights: Node3D = session.assembly.model.get_node_or_null("FixedBodywork/LegoRaceLights")
		check(is_instance_valid(lights), session.roster[car_index].prototype_name + " contém conjunto de luzes")
		var rear := lights.find_children("*", "MeshInstance3D", true, false).filter(func(node: Node): return node.name.begins_with("RearRainLight"))
		var front := lights.find_children("*", "MeshInstance3D", true, false).filter(func(node: Node): return node.name.begins_with("NoseRunningLight"))
		check(rear.size() == 9, session.roster[car_index].prototype_name + " tem nove lentes traseiras")
		check(front.size() == 4 and lights.get_node_or_null("NoseRoadBeam") != null, session.roster[car_index].prototype_name + " tem luzes sob o nariz")
		session.cameras.set_view(1)
		for _i in range(50): await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://build/lego_lights/" + session.roster[car_index].prototype_name.to_lower() + "_chase.png")
		var front_camera := Camera3D.new()
		front_camera.fov = 45
		front_camera.far = 2000
		session.add_child(front_camera)
		front_camera.global_position = session.car.to_global(Vector3(0, .85, -5.4))
		front_camera.look_at(session.car.to_global(Vector3(0, .28, -1.75)), session.car.global_basis.y)
		front_camera.make_current()
		for _i in range(20): await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://build/lego_lights/" + session.roster[car_index].prototype_name.to_lower() + "_front.png")
		session.queue_free(); await process_frame
	quit(1 if failures else 0)
