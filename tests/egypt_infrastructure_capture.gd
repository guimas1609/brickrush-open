extends SceneTree

func _initialize() -> void:
	call_deferred("capture")

func capture() -> void:
	root.size=Vector2i(1280,720)
	var session: Node3D=load("res://scenes/egypt_pyramids.tscn").instantiate()
	root.add_child(session)
	for frame in 90:
		await process_frame
	session.car.hide()
	for canvas: CanvasLayer in session.find_children("*","CanvasLayer",true,false):
		canvas.hide()
	var stand:=session.find_child("DesertGrandstand",true,false) as Node3D
	assert(stand != null,"Arquibancada não foi criada")
	var crowd:=stand.find_child("BlockySpectators",true,false)
	assert(crowd != null and crowd.get_child_count()==36,"Plateia incompleta")
	var camera:=Camera3D.new()
	session.add_child(camera)
	camera.fov=53
	camera.position=stand.global_position-stand.global_transform.basis.z*31.0+Vector3.UP*8.5
	camera.look_at(stand.global_position+Vector3.UP*4.4)
	camera.make_current()
	for frame in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	var image:=root.get_texture().get_image()
	print("EGYPT_INFRASTRUCTURE stand=1 crowd=",crowd.get_child_count()," error=",image.save_png("res://build/egypt/infrastructure.png"))
	quit()
