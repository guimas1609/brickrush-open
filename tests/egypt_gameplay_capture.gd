extends SceneTree

# Visual review through the game's own chase camera, HUD and physics contacts.
# Run with a graphics driver (not --headless) and --fixed-fps 60.
var session: Node3D
var directory := "res://build/egypt/gameplay_review"
var stage := "before"

func _initialize() -> void:
	call_deferred("capture")

func capture() -> void:
	root.size = Vector2i(1280, 720)
	var args := OS.get_cmdline_user_args()
	stage = args[0] if not args.is_empty() else "before"
	var weather := args[1] if args.size() > 1 else "sun"
	directory += "/" + weather
	DirAccess.make_dir_recursive_absolute(directory)
	root.get_node("GameSelection").selected_weather = weather
	if args.size() > 2:
		root.get_node("GameSelection").selected_car = int(args[2])
		root.get_node("GameSelection").launched_from_menu = true
		directory += "/car_" + args[2]
		DirAccess.make_dir_recursive_absolute(directory)
	session = load("res://scenes/egypt_pyramids.tscn").instantiate()
	root.add_child(session)
	session.car.driver.automated = true
	for frame in 90:
		await physics_frame
	assert(session.car.grounded_wheels == 4, "Capture must use a grounded car.")
	session.car.freeze = true
	session.cameras.motion_enabled = false
	session.cameras.set_view(1)
	for frame in 30:
		await process_frame
	await save_view("chase")
	session.cameras.mouse_look = Vector2(.95, .10)
	for frame in 60:
		await process_frame
	await save_view("orbit")
	# Start just outside the road and drive with real wheel/sand contacts.
	# Use the open runoff beyond the new starting gantry; its stone columns
	# now occupy the old off-road sample at the start line.
	var pose: Transform3D = session.track.road_transform(48)
	pose.origin += session.track.sides[48] * (session.track.road_width * .5 + 4.0)
	session.car.transform = pose
	session.car.reset_physics_interpolation()
	session.car.freeze = false
	session.cameras.mouse_look = Vector2.ZERO
	session.cameras.reset_feedback()
	for frame in 60:
		await physics_frame
	session.car.linear_velocity = -pose.basis.z * 15.0
	session.car.driver.throttle = .45
	for frame in 90:
		await physics_frame
	await save_view("dust")
	print("GAMEPLAY_CAPTURE weather=", weather, " loose_contacts=", session.car.wheel_contacts.map(func(contact: Dictionary): return contact.get("loose", false)))
	assert(session.car.wheel_contacts.all(func(contact: Dictionary): return contact.get("loose", false)), "Dust review must exercise real loose-ground contacts.")
	# Let the carry-over dust expire on asphalt without resetting its timers.
	session.car.driver.throttle = 0.0
	session.car.linear_velocity = Vector3.ZERO
	session.car.angular_velocity = Vector3.ZERO
	session.car.transform = session.track.spawn_transform()
	session.car.reset_physics_interpolation()
	session.cameras.reset_feedback()
	for frame in 330:
		await physics_frame
	var sand: Node3D
	for child: Node in session.get_children():
		if child.get_script() == load("res://scripts/egypt_sand_effect.gd"):
			sand = child
	assert(sand.timers.all(func(value: float): return value == 0.0), "Sand trails must expire after returning to asphalt.")
	assert(sand.emitters.all(func(emitter: CPUParticles3D): return not emitter.emitting), "Dry road cannot keep emitting sand.")
	var bridge: Node3D = get_first_node_in_group("egypt_stone_bridge")
	session.car.transform = session.track.road_transform(session.track.nearest_index(bridge.position))
	session.car.reset_physics_interpolation()
	session.cameras.reset_feedback()
	for frame in 60:
		await physics_frame
	session.car.linear_velocity = -session.car.basis.z * 15.0
	for frame in 60:
		await physics_frame
	assert(session.find_child("DunePassageDust",true,false)==null,"Stone bridge cannot emit the old dune dust.")
	await save_view("bridge")
	print("GAMEPLAY_EFFECTS_OK sand_to_asphalt=expired stone_bridge=no_artificial_dust")
	quit()

func save_view(label: String) -> void:
	await RenderingServer.frame_post_draw
	var path := directory + "/" + stage + "_" + label + ".png"
	assert(root.get_texture().get_image().save_png(path) == OK)
	print("GAMEPLAY_CAPTURE ", path)
