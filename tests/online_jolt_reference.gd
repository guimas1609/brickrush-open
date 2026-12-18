extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var selection = root.get_node("GameSelection")
	selection.selected_mode = "training"
	selection.selected_map = "rio"
	selection.ghost_enabled = false
	selection.launched_from_menu = true
	var session = load("res://scenes/cristo_technic.tscn").instantiate()
	root.add_child(session)
	while not session.started: await process_frame
	var local = session.car
	var other = load("res://scenes/f1_car.tscn").instantiate()
	other.geometry_length_scale = local.geometry_length_scale
	session.add_child(other)
	local.driver.automated = true
	other.driver.automated = true
	var track = session.track
	var gate: Node3D = track.get_node_or_null("Generated/Checkpoint0")
	var index: int = track.nearest_index(gate.global_position if gate else track.spawn_transform().origin)
	var distance := 0.0
	while distance < 6.0:
		var previous := posmod(index - 1, track.points.size())
		distance += track.points[index].distance_to(track.points[previous])
		index = previous
	var grid: Transform3D = track.road_transform(index)
	grid.origin += Vector3.UP * 0.15
	for scenario in ["lateral", "rear", "fast", "sustained"]:
		var axis := -grid.basis.z if scenario == "rear" else grid.basis.x
		var spacing := 5.0 if scenario == "rear" else 3.0
		if scenario == "sustained": spacing = 1.3
		var a := grid
		var b := grid
		a.origin -= axis * spacing
		b.origin += axis * spacing
		local.reset_to(a)
		other.reset_to(b)
		await physics_frame
		await physics_frame
		var impacts: Array = []
		var collect := func(strength): impacts.append(strength)
		local.impact.connect(collect)
		local.linear_velocity = axis * (38.0 if scenario == "fast" else (24.0 if scenario == "rear" else (2.0 if scenario == "sustained" else 12.0)))
		other.linear_velocity = axis * (4.0 if scenario == "rear" else (-38.0 if scenario == "fast" else (0.0 if scenario == "sustained" else -12.0)))
		var peak_y := 0.0
		for frame in 90:
			await physics_frame
			peak_y = maxf(peak_y, maxf(local.linear_velocity.y, other.linear_velocity.y))
			if impacts.size() == 1 and frame < 50:
				print("OFFLINE_JOLT ", scenario, " position=", local.global_position, " velocity=", local.linear_velocity, " angular=", local.angular_velocity, " health=", local.durability)
				break
		assert(not impacts.is_empty() or scenario == "sustained", "Impacto esperado em " + scenario)
		print("OFFLINE_JOLT_VERTICAL ", scenario, " peak_y=", peak_y, " impacts=", impacts.size())
		local.impact.disconnect(collect)
	quit()
