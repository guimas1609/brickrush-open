extends SceneTree

func _initialize() -> void:
	call_deferred("capture")

func capture() -> void:
	root.size=Vector2i(1280,720)
	var session: Node3D=load("res://scenes/egypt_pyramids.tscn").instantiate()
	root.add_child(session)
	for frame in 45:
		await process_frame
	for canvas: CanvasLayer in session.find_children("*","CanvasLayer",true,false):
		canvas.hide()
	var index:=int(session.track.points.size()*.72)
	var center: Vector3=session.track.points[index]
	var forward: Vector3=(session.track.points[(index+1)%session.track.points.size()]-session.track.points[posmod(index-1,session.track.points.size())]).normalized()
	var camera:=Camera3D.new(); camera.fov=54; camera.position=center-forward*33+Vector3.UP*7; session.add_child(camera)
	camera.look_at(center+forward*4+Vector3.UP*2.8); camera.make_current()
	for frame in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	var image:=root.get_texture().get_image()
	print("EGYPT_SECTOR3_CAPTURE ",image.get_size()," error=",image.save_png("res://build/egypt/sector3_stone_bridge.png"))
	quit()
