extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var selection = root.get_node("GameSelection")
	selection.selected_mode = "ai"; selection.selected_map = "egypt"; selection.selected_weather = "sunset"; selection.selected_car = selection.index_for("p16lego"); selection.selected_rules = "normal"; selection.launched_from_menu = true
	var session = load("res://scenes/egypt_pyramids.tscn").instantiate()
	root.add_child(session)
	for frame in 30: await physics_frame
	var grid = session.get_node("AiGrid")
	var site = load("res://scripts/egypt_layout.gd").sphinx_site()
	var center: int = session.track.nearest_index(Vector3(site.faces.x, 0, site.faces.y))
	grid.phase = "racing"
	var field: Array = [session.car]
	field.append_array(grid.cars)
	for i in field.size():
		var car = field[i]
		var pose: Transform3D = session.track.road_transform(posmod(center - 35 - int(i / 2) * 4, session.track.points.size()))
		pose.origin += pose.basis.x * (-2.2 if i % 2 == 0 else 2.2)
		car.global_transform = pose; car.reset_physics_interpolation(); car.freeze = false
		for child in car.get_children():
			if child.get_script() == load("res://scripts/prototype_ai.gd"): child.set_physics_process(true)
	var pilot = load("res://scripts/prototype_ai.gd").new(); pilot.car = session.car; pilot.track = session.track; pilot.other = grid.cars[0]; session.car.add_child(pilot)
	grid._wire_field_awareness()
	var starts: Array = []
	for car in field: starts.append(car.global_position)
	for frame in 1800: await physics_frame
	var moving := 0
	for i in field.size():
		if field[i].global_position.distance_to(starts[i]) > 12.0: moving += 1
	var passed := 0
	for car in field:
		var current: int = session.track.nearest_index(car.global_position)
		if posmod(current - center, session.track.points.size()) >= 43 and posmod(current - center, session.track.points.size()) < session.track.points.size() / 2: passed += 1
	print("EGYPT_BRICK_DRIVE moving=", moving, "/", field.size(), " passed=", passed, "/", field.size(), " player_distance=", session.car.global_position.distance_to(starts[0]))
	assert(moving >= 8, "Os carros devem conseguir atravessar o trecho")
	assert(passed >= 1, "Ao menos um carro deve completar o trecho em teste")
	quit()
