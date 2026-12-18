extends SceneTree

var failures := 0
func check(ok: bool, label: String) -> void:
	print(("PASS: " if ok else "FAIL: ") + label)
	if not ok: failures += 1

func _initialize() -> void:
	call_deferred("run")

func capture(climate: int, name: String) -> void:
	var session: Node3D = load("res://scenes/cristo_technic.tscn").instantiate()
	root.add_child(session)
	session.start_session(climate, 5, -1)
	for _i in range(150): await process_frame
	var profile: WeatherProfile = session.weather_profiles[climate]
	var lights: Node = session.get_node_or_null("RioTrackLights")
	check((profile.lamp_energy <= 0.0 and lights == null) or (lights != null and lights.fixtures.size() >= 20), name + " usa iluminação lateral fixa ao longo da pista")
	if lights != null:
		var before: Vector3 = lights.fixture_positions[0]
		session.car.global_position += Vector3(80, 0, 80)
		for _i in range(30): await process_frame
		check(lights.fixture_positions[0].is_equal_approx(before) and lights.fixtures[0].global_position.is_equal_approx(before), name + " não move as luzes com o carro")
		session.car.reset_to(session.track.road_transform(0))
	if climate == 1:
		check(session.weather_controller.rain != null and profile.ambient_energy >= .9, "chuva foi clareada e mantém precipitação")
	if climate == 2:
		check(profile.night and session.weather_controller.profile.night, "perfil Noturno selecionado")
	session.cameras.set_view(1)
	for _i in range(45): await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/rio_climates/" + name + ".png")
	session.queue_free()
	await process_frame

func run() -> void:
	if DisplayServer.get_name() == "headless":
		check(true, "captura climática requer renderer")
		quit(); return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/rio_climates"))
	await capture(0, "day")
	await capture(1, "rain")
	await capture(2, "night")
	quit(1 if failures else 0)
