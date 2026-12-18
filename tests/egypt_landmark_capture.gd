extends SceneTree

func _initialize() -> void:
	call_deferred("capture")

func capture() -> void:
	root.size = Vector2i(1280, 720)
	var session: Node3D = load("res://scenes/egypt_pyramids.tscn").instantiate()
	root.add_child(session)
	for frame in 90:
		await process_frame
	for canvas: CanvasLayer in session.find_children("*", "CanvasLayer", true, false):
		canvas.hide()
	var stands := session.find_children("DesertGrandstand*", "Node3D", true, false)
	var landmarks := session.find_child("DesertTracksideLandmarks", true, false)
	assert(stands.size() == 4, "Four grandstands must frame the Egypt circuit.")
	assert(landmarks != null and landmarks.get_child_count() >= 12, "Trackside landmark set is incomplete.")
	var spectators := 0
	for stand in stands:
		assert(stand.has_meta("crowd_kit") and stand.spectator_count > 70, "Each stand must use the reusable crowd kit.")
		spectators += stand.spectator_count
	assert(spectators > 400, "Four populated event areas must frame the track.")
	var camera := Camera3D.new()
	camera.fov = 50
	session.add_child(camera)
	var target_stand := stands[0] as Node3D
	camera.position = target_stand.global_position - target_stand.global_transform.basis.z * 28.0 + Vector3.UP * 8.0
	camera.look_at(target_stand.global_position + Vector3.UP * 4.0)
	camera.make_current()
	for frame in 12:
		await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	print("EGYPT_LANDMARKS stands=", stands.size(), " spectators=", spectators, " landmarks=", landmarks.get_child_count(), " error=", image.save_png("res://build/egypt/landmarks_close.png"))
	quit()
