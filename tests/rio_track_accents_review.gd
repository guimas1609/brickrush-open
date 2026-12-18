extends SceneTree
var failures := 0
func check(ok: bool, label: String) -> void:
	print(("PASS: " if ok else "FAIL: ") + label)
	if not ok: failures += 1
func _initialize() -> void: call_deferred("run")
func capture(climate: int, label: String) -> void:
	var session: Node3D = load("res://scenes/cristo_technic.tscn").instantiate()
	root.add_child(session); session.start_session(climate, 5, -1)
	for _i in range(130): await process_frame
	var markers: Node = session.get_node_or_null("RioRunwayMarkers")
	var road: MeshInstance3D = session.track.get_node("Generated/Asphalt").get_child(0)
	var road_shader: ShaderMaterial = road.material_override
	check(road_shader.get_shader_parameter("night") == (climate == 2), label + " aplica mosaico contínuo nas bordas da pista")
	check(is_instance_valid(markers) and markers.marker_positions.size() > 80 and markers.visible == (climate == 2), label + " aplica marcadores somente à noite")
	check(markers.amber.multimesh.instance_count > 0 and markers.white.multimesh.instance_count > 0, label + " separa âmbar nas curvas e branco nas retas")
	var first: Vector3 = markers.marker_positions[0]
	session.car.global_position += Vector3(100, 0, 100)
	for _i in range(20): await process_frame
	check(markers.marker_positions[0].is_equal_approx(first), label + " mantém marcadores fixos")
	var camera := Camera3D.new(); camera.far=2500; camera.fov=56; session.add_child(camera)
	var bay: int = session.track.index_at_distance(session.track.distances[session.track.spiral_exit] + 170.0)
	var point: Vector3 = session.track.points[bay]
	var side: Vector3 = session.track.road_sides[bay]
	var forward: Vector3 = (session.track.points[posmod(bay + 4, session.track.points.size())] - point).normalized()
	camera.position = point + side * 5.5 - forward * 10.0 + Vector3.UP * 4.0
	camera.look_at(point + side * 5.4 + forward * 7.0)
	camera.make_current()
	for _i in range(45): await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/rio_accents/" + label + ".png")
	session.queue_free(); await process_frame
func run() -> void:
	if DisplayServer.get_name() == "headless": quit(); return
	DirAccess.make_dir_recursive_absolute("res://build/rio_accents")
	await capture(0, "day_mirante")
	await capture(2, "night_mirante")
	quit(1 if failures else 0)
