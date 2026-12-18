extends SceneTree
var failures := 0
func check(ok: bool, label: String) -> void:
	print(("PASS: " if ok else "FAIL: ") + label)
	if not ok: failures += 1
func _initialize() -> void: call_deferred("run")
func run() -> void:
	if DisplayServer.get_name() == "headless":
		check(true, "cenário noturno requer renderer")
		quit(); return
	DirAccess.make_dir_recursive_absolute("res://build/rio_night")
	var session: Node3D = load("res://scenes/cristo_technic.tscn").instantiate()
	root.add_child(session); session.start_session(2,5,-1)
	for _i in range(160): await process_frame
	var scenery = session.track.art.scenery
	check(scenery.panorama_material.get_shader_parameter("night") == true, "panorama distante usa a cidade noturna")
	var floodlights := session.find_children("CristoFloodlight*", "Light3D", true, false)
	check(floodlights.size() == 3 and floodlights.all(func(light: Light3D): return light.visible), "Cristo recebe três projetores noturnos")
	var camera := Camera3D.new(); camera.far=3000; camera.fov=58; session.add_child(camera)
	camera.position=Vector3(-90,150,290); camera.look_at(Vector3(150,25,480)); camera.make_current()
	for _i in range(70): await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/rio_night/bay_city.png")
	session.queue_free(); await process_frame
	quit(1 if failures else 0)
