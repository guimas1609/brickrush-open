extends SceneTree

# Repeatable screenshots of the actual Egypt scene, before/after material edits.
func _initialize() -> void:
	call_deferred("capture")

func capture() -> void:
	root.size = Vector2i(1280, 720)
	var args := OS.get_cmdline_user_args()
	var stage := args[0] if not args.is_empty() else "after"
	var weather := args[1] if args.size() > 1 else "sun"
	root.get_node("GameSelection").selected_weather = weather
	var directory := "res://build/egypt/sand_review"
	DirAccess.make_dir_recursive_absolute(directory)
	var session: Node3D = load("res://scenes/egypt_pyramids.tscn").instantiate()
	root.add_child(session)
	for frame in 60:
		await process_frame
	var suns := session.find_children("*", "DirectionalLight3D", true, false)
	assert(suns.size() == 2, "Every Egypt weather preset must have sun and sky fill.")
	assert(session.car.grounded_wheels == 4, "Car must still settle on the road.")
	var texture: Texture2D = load("res://assets/textures/egypt/sand_ripples_generated_v1.png")
	assert(texture.get_image().has_mipmaps(), "Sand needs mipmaps at shallow viewing angles.")
	print("SAND_REVIEW_CHECK weather=", weather, " suns=", suns.size(), " grounded=", session.car.grounded_wheels, " mipmaps=", texture.get_image().has_mipmaps())
	session.car.freeze = true
	session.cameras.set_process(false)
	for canvas: CanvasLayer in session.find_children("*", "CanvasLayer", true, false):
		canvas.hide()
	var camera := Camera3D.new()
	camera.far = 1700
	camera.fov = 58
	session.add_child(camera)
	camera.make_current()
	for view in ["trackside", "shoulder", "distance", "north", "east", "overview"]:
		var index: int = 16 if view != "distance" else int(session.track.points.size() * .38)
		if view == "north": index = int(session.track.points.size() * .64)
		if view == "east": index = int(session.track.points.size() * .48)
		var center: Vector3 = session.track.points[index]
		var forward: Vector3 = -session.track.road_transform(index).basis.z
		var side: Vector3 = session.track.sides[index]
		if view == "overview":
			camera.position = Vector3(330, 180, 370)
			camera.look_at(Vector3(-30, 0, 0))
		elif view == "north" or view == "east":
			camera.position = center + Vector3.UP * 2.4
			camera.look_at(center + side * 90.0 + Vector3.UP * 4.0)
		elif view == "shoulder":
			camera.position = center + side * 13.0 - forward * 5.0 + Vector3.UP * 2.4
			camera.look_at(center + side * 18.0 + forward * 8.0)
		else:
			camera.position = center - forward * 12.0 + side * 3.0 + Vector3.UP * 4.0
			camera.look_at(center + forward * 30.0 + side * 2.0)
		for frame in 16:
			await process_frame
		# Also exercise filtering over camera motion, not just a frozen frame.
		var original_position := camera.position
		for frame in 24:
			camera.position = original_position + forward * float(frame) * 0.12
			await process_frame
		camera.position = original_position
		for frame in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		var error := root.get_texture().get_image().save_png(directory + "/" + stage + "_" + view + ".png")
		print("SAND_REVIEW ", stage, " ", view, " save=", error)
	session.queue_free()
	await process_frame
	quit()
