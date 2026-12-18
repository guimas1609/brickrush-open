extends SceneTree

func _initialize() -> void:
	call_deferred("capture")

func capture() -> void:
	root.size = Vector2i(1280,720)
	var session: Node3D = load("res://scenes/egypt_pyramids.tscn").instantiate()
	root.add_child(session)
	for frame in 120:
		await process_frame
	print("EGYPT_STAGE1 car_y=", session.car.position.y, " grounded_wheels=", session.car.grounded_wheels, " on_circuit=", session.track.is_on_circuit(session.car.position))
	for canvas: CanvasLayer in session.find_children("*","CanvasLayer",true,false):
		canvas.hide()
	session.car.freeze = true
	for frame in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	print("EGYPT_STAGE1_CAPTURE ", image.get_size(), " error=", image.save_png("res://build/egypt/stage1_race.png"))
	quit()
