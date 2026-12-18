extends SceneTree

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var selection = root.get_node("GameSelection")
	selection.selected_mode = "ai"; selection.selected_map = "egypt"; selection.selected_weather = "sunset"; selection.launched_from_menu = true
	var session = load("res://scenes/egypt_pyramids.tscn").instantiate(); root.add_child(session)
	for i in 30: await physics_frame
	var audio = get_first_node_in_group("brick_effect_audio")
	assert(audio != null and audio.voices.size() == 8 and audio.sounds.size() == 13)
	for effect in audio.sounds:
		assert(audio.sounds[effect].data.size() > 1000, "Cada som deve conter amostras")
	var wall = session.find_child("EgyptBrickWallCollision", true, false)
	assert(wall != null and wall.collision_layer == 1)
	var shape: ConcavePolygonShape3D = wall.get_child(0).shape
	var faces := shape.get_faces()
	assert(faces.size() > 3)
	var center: Vector3 = (faces[12] + faces[13] + faces[14]) / 3.0
	var normal: Vector3 = (faces[13] - faces[12]).cross(faces[14] - faces[12]).normalized()
	var query := PhysicsRayQueryParameters3D.create(center + normal * 2.0, center - normal * 2.0, 1)
	var result: Dictionary = session.get_world_3d().direct_space_state.intersect_ray(query)
	assert(not result.is_empty() and result.collider == wall, "O raio deve atingir o muro físico")
	var car = session.car
	var impacts := [0]
	car.impact.connect(func(_strength: float): impacts[0] += 1)
	car.freeze = false; car.driver.automated = true
	var start := center + normal * 5.0; start.y = .82
	car.global_transform = Transform3D(Basis.looking_at(-normal, Vector3.UP), start)
	car.reset_physics_interpolation(); car.linear_velocity = -normal * 25.0
	for i in 60: await physics_frame
	assert(impacts[0] > 0, "O carro deve registrar o impacto físico no muro")
	print("WALL_IMPACTS ", impacts[0], " durability=", car.durability)
	print("WALL_AUDIO_OK faces=", faces.size(), " sounds=", audio.sounds.size(), " voices=", audio.voices.size())
	quit()
