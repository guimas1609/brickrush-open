extends SceneTree

func _initialize() -> void:
	call_deferred("capture")

func capture() -> void:
	root.size=Vector2i(1280,720)
	var session: Node3D=load("res://scenes/egypt_pyramids.tscn").instantiate()
	root.add_child(session)
	for frame in 90: await process_frame
	for canvas: CanvasLayer in session.find_children("*","CanvasLayer",true,false): canvas.hide()
	var camera:=Camera3D.new()
	camera.fov=48
	camera.position=Vector3(-187,7,-20)
	session.add_child(camera)
	camera.look_at(Vector3(-187,5,5))
	camera.make_current()
	for frame in 12: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/egypt/crowd_close.png")
	quit()
