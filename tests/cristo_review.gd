extends SceneTree
var failures := 0
func _initialize(): call_deferred("run")
func check(ok: bool, label: String):
	print(("PASS " if ok else "FAIL ")+label)
	if not ok: failures += 1
func frames(n: int):
	for i in range(n): await process_frame
func run():
	root.size = Vector2i(1440,900)
	var session = load("res://scenes/cristo_technic.tscn").instantiate()
	root.add_child(session)
	session.start_session(0)
	session.car.driver.automated = true
	for i in range(180): await physics_frame
	check(session.car.grounded_wheels>=2,"spawn apoiado na pista")
	check(session.track.length_m>1500,"circuito completo acima de 1500m")
	check(session.track.get_node("Generated").find_children("Checkpoint*","Area3D",false,false).size()==5,"cinco checkpoints")
	print("LENGTH ",session.track.length_m," POINTS ",session.track.points.size())
	var steepest := 0.0
	for i in range(session.track.points.size()):
		var a: Vector3 = session.track.points[i]
		var b: Vector3 = session.track.points[(i+1)%session.track.points.size()]
		steepest = maxf(steepest,absf(b.y-a.y)/Vector2(b.x-a.x,b.z-a.z).length())
	check(steepest<.25,"rampas abaixo de 25%")
	check(not session.track.is_on_circuit(Vector3(85,60,0)),"níveis separados na validação de pista")
	var missing := 0
	var obstructed := 0
	var space: PhysicsDirectSpaceState3D = session.get_world_3d().direct_space_state
	for point: Vector3 in session.track.points:
		var ray := PhysicsRayQueryParameters3D.create(point+Vector3.UP,point-Vector3.UP,1)
		var hit := space.intersect_ray(ray)
		if hit.is_empty(): missing += 1
		var clearance := PhysicsRayQueryParameters3D.create(point+Vector3.UP*.1,point+Vector3.UP*3.5,1)
		if not space.intersect_ray(clearance).is_empty(): obstructed += 1
	check(missing==0,"piso contínuo em todas as amostras do traçado")
	check(obstructed==0,"altura livre para carro em todo o circuito")
	var sample = load("res://scripts/cristo_track.gd").new()
	var start := Vector3(1,2,3)
	var finish := Vector3(8,22,-5)
	sample.beam(sample,start,finish,.5,Color.WHITE)
	var transform: Transform3D = sample.batches[str(Color.WHITE)].transforms[0]
	check((transform*Vector3(0,0,.5)).distance_to(start)<.001 and (transform*Vector3(0,0,-.5)).distance_to(finish)<.001,"vigas inclinadas preservam os pontos de encaixe")
	sample.free()
	session.car.freeze = true
	if DisplayServer.get_name()!="headless":
		var camera := Camera3D.new()
		camera.far = 2500
		camera.fov = 58
		session.add_child(camera)
		camera.make_current()
		for shot in ["overview","spiral","drive","technic_detail","bay","approach","banked","monument"]:
			if shot=="overview":
				camera.position = Vector3(410,360,540)
				camera.look_at(Vector3(-50,55,10))
			elif shot=="spiral":
				camera.position = Vector3(175,155,205)
				camera.look_at(Vector3(0,98,0))
			elif shot=="drive":
				session.cameras.set_view(1)
			elif shot=="technic_detail":
				camera.make_current()
				var at: Vector3 = session.track.points[8]
				camera.position = at+Vector3(4,2.2,4)
				camera.look_at(at+Vector3(8.5,.6,0))
			elif shot=="bay":
				camera.make_current()
				camera.position = Vector3(-90,150,290)
				camera.look_at(Vector3(150,25,480))
			elif shot=="monument":
				camera.make_current()
				camera.position = Vector3(52,133,69)
				camera.look_at(Vector3(0,110,0))
			else:
				var index: int = session.track.nearest_index(Vector3(0,87,-128)) if shot=="approach" else session.track.spiral_entry+55
				session.car.global_transform = session.track.road_transform(index)
				session.car.reset_physics_interpolation()
				session.cameras.reset_feedback()
				session.cameras.set_view(1)
			await frames(120 if shot in ["approach","banked"] else 45)
			if shot=="approach":
				check(session.cameras.chase.is_position_in_frustum(Vector3(0,128,0)),"topo do Cristo cabe na câmera de aproximação")
				print("APPROACH car=",session.car.position," camera=",session.cameras.chase.global_position," fov=",session.cameras.chase.fov," head_pixel=",session.cameras.chase.unproject_position(Vector3(0,128,0)))
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://build/cristo/"+shot+".png")
			print("CAPTURE ",shot)
	print("CRISTO failures=",failures," max_slope=",steepest)
	quit(1 if failures else 0)



