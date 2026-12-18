extends SceneTree
var failures:=0
func _initialize(): call_deferred("run")
func frames(n: int):
	for i in range(n): await process_frame
func check(ok: bool,label: String):
	print(("PASS " if ok else "FAIL ")+label)
	if not ok: failures+=1
func run():
	root.size=Vector2i(1280,720)
	for climate in [0,1]:
		var session=load("res://scenes/cristo_technic.tscn").instantiate()
		root.add_child(session)
		session.start_session(climate,0)
		for i in range(150): await physics_frame
		session.car.freeze=true
		session.car.driver.automated=true
		session.car.linear_velocity=Vector3(0,0,-40)
		check(session.motion_effects.size()==1 and session.engine_voices.size()==1,"uma câmera de efeitos e um motor em treino solo")
		for view in [0,1,2]:
			session.cameras.set_view(view)
			await frames(90)
			check(session.motion_effects[0].strength>.97,"solo clima %d câmera %d recebe movimento" % [climate,view])
			if view==0 and DisplayServer.get_name()!="headless":
				var protected_area: Vector4=session.motion_effects[0].material.get_shader_parameter("mirror_left")
				check(protected_area.z>protected_area.x and protected_area.w>protected_area.y,"retrovisor protegido do desfoque")
			if DisplayServer.get_name()!="headless":
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png("res://build/rio_immersion/after/solo_%s_camera%d.png" % ["rain" if climate else "sun",view])
		session.queue_free()
		await frames(3)
	print("RIO_SOLO_CLIMATES failures=",failures)
	quit(1 if failures else 0)
