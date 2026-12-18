extends SceneTree

var failures: int = 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool,label: String) -> void:
	print(("PASS: " if ok else "FAIL: ")+label)
	if not ok:
		failures += 1

func bounds(node: Node, camera: Camera3D, result: Array[Vector2]) -> void:
	if node is VisualInstance3D and node.is_visible_in_tree() and node.layers & camera.cull_mask:
		var box: AABB = node.get_aabb()
		for i: int in range(8):
			result.append(camera.unproject_position(node.global_transform*box.get_endpoint(i)))
	for child: Node in node.get_children():
		bounds(child,camera,result)

func _run() -> void:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(1600,900)
	viewport.own_world_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var session: Node3D = load("res://scenes/reference_stage.tscn").instantiate()
	viewport.add_child(session)
	session.car.driver.automated = true
	session.intro_seconds = 20
	await create_timer(2.0).timeout
	var halo: Node3D = session.car.get_node("Halo")
	check(halo.get_parent()==session.car,"halo único ligado ao chassi")
	check(halo.WIDTH==0.95 and halo.SECTION>=0.07 and halo.SECTION<=0.09,"halo com proporções compactas")
	var camera := Camera3D.new()
	viewport.add_child(camera)
	var pose: Transform3D = session.car.get_global_transform_interpolated()
	var views := {"front":Vector3(4,2,-6),"side":Vector3(7,1.8,0),"rear":Vector3(-4,2,6)}
	for label: String in views:
		camera.global_position = pose*views[label]
		camera.look_at(pose*Vector3(0,0.15,0))
		camera.fov = 48
		camera.make_current()
		await create_timer(0.15).timeout
		await RenderingServer.frame_post_draw
		viewport.get_texture().get_image().save_png("res://build/car_"+label+".png")
	for internal: bool in [false,true]:
		session.cameras.cockpit_active = internal
		var active: Camera3D = session.cameras.cockpit if internal else session.cameras.chase
		active.make_current()
		await create_timer(0.15).timeout
		await RenderingServer.frame_post_draw
		viewport.get_texture().get_image().save_png("res://build/car_cockpit.png" if internal else "res://build/car_chase.png")
		if not internal:
			var points: Array[Vector2] = []
			bounds(session.car,active,points)
			var rect := Rect2(points[0],Vector2.ZERO)
			for point: Vector2 in points:
				rect = rect.expand(point)
			var width := rect.size.x/1600.0
			var margin := 1.0-rect.end.y/900.0
			print("FRAMING width=",width," bottom=",margin," rect=",rect)
			check(width>=0.40 and width<=0.48,"carro ocupa 40–48% da largura")
			check(margin>=0.05 and margin<=0.08 and rect.position.y>0,"carro inteiro e margem inferior 5–8%")
	# Both detachable wings retain their own visual geometry and restore together.
	for part: VehiclePart in session.car.parts:
		if part.detachable:
			session.car.detach_part(part)
			check(not part.attached and not part.visible,"desprendimento "+part.part_id)
	check(session.car.debris.size()==2,"duas asas criam dois detritos")
	session.car.reset_to(session.track.spawn_transform())
	check(session.car.debris.is_empty(),"reposicionamento remove ambos os detritos")
	for part: VehiclePart in session.car.parts:
		if part.detachable:
			check(part.attached and part.visible,"restauração "+part.part_id)
	session.queue_free()
	await process_frame
	await create_timer(0.1).timeout
	viewport.queue_free()
	await process_frame
	quit(0 if failures==0 else 1)
