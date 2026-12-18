extends SceneTree

func _initialize() -> void:
	call_deferred("check")

func check() -> void:
	var weather := OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "sun"
	root.get_node("GameSelection").selected_weather = weather
	var session: Node3D = load("res://scenes/egypt_pyramids.tscn").instantiate()
	root.add_child(session)
	for frame in 90:
		await process_frame
	var environments := session.find_children("*", "WorldEnvironment", true, false)
	var lights := session.find_children("*", "DirectionalLight3D", true, false)
	assert(environments.size() == 1 and lights.size() == 2, "Egypt weather needs a sun and a shadowless sky fill.")
	var environment: Environment = (environments[0] as WorldEnvironment).environment
	var sun: DirectionalLight3D = session.get_node("DesertSun")
	var fill: DirectionalLight3D = session.get_node("DesertSkyFill")
	assert(not fill.shadow_enabled and fill.sky_mode == DirectionalLight3D.SKY_MODE_LIGHT_ONLY)
	assert(environment.ssao_enabled and environment.ambient_light_energy > .30, "Trackside geometry needs readable ambient occlusion and fill light.")
	assert(sun.shadow_enabled and sun.directional_shadow_max_distance >= 640.0, "Long Egypt shadows must cover trackside scenery.")
	assert(session.car.grounded_wheels == 4, "Lighting changes cannot affect vehicle grounding.")
	print("EGYPT_LIGHTING_OK weather=", weather, " ambient=", environment.ambient_light_energy, " exposure=", environment.tonemap_exposure, " sun=", sun.light_energy, " shadows=", sun.directional_shadow_max_distance)
	quit()
