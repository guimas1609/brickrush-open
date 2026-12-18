extends SceneTree

func _initialize() -> void:
	call_deferred("capture")

func capture() -> void:
	root.size = Vector2i(1280,720)
	var session: Node3D = load("res://scenes/egypt_pyramids.tscn").instantiate()
	root.add_child(session)
	for frame in 90: await process_frame
	session.car.freeze = true
	for canvas: CanvasLayer in session.find_children("*","CanvasLayer",true,false): canvas.hide()
	var camera := Camera3D.new()
	camera.far = 1800
	camera.fov = 54
	session.add_child(camera)
	camera.position = Vector3(230,112,260)
	camera.look_at(Vector3(-28,14,-20))
	camera.make_current()
	for frame in 12: await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	print("EGYPT_CAPTURE ",image.get_size()," error=",image.save_png("res://build/egypt/overview_v2.png"))
	quit()
