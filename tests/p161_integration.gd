extends SceneTree

var failures: int = 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	print(("PASS: " if ok else "FAIL: ")+message)
	if not ok:
		failures += 1

func frames(count: int) -> void:
	for i: int in range(count):
		await physics_frame

func run() -> void:
	var session: Node3D = load("res://scenes/p161_track.tscn").instantiate()
	root.add_child(session)
	var car: RacingCar = session.car
	car.driver.automated = true
	await frames(120)
	var wheel_count := 0
	var wheels_round := true
	for rotor: Node3D in car.wheel_rotors:
		for child: Node in rotor.get_children():
			if child.name.begins_with("FrontWheel") or child.name.begins_with("RearWheel"):
				wheel_count += 1
				var minimum_radius := INF
				var maximum_radius := 0.0
				for step: int in range(24):
					var angle := TAU*step/24.0
					var radial: Vector3 = child.transform.basis*Vector3(0,cos(angle)*0.43,sin(angle)*0.43)
					minimum_radius = minf(minimum_radius,radial.length())
					maximum_radius = maxf(maximum_radius,radial.length())
				wheels_round = wheels_round and maximum_radius-minimum_radius<0.0001
	check(wheel_count==4,"quatro rodas P16.1 nos pivôs físicos animados")
	check(wheels_round,"raio visual constante durante a rotação das quatro rodas")
	check(session.p161.has_node("HumanCockpit/ClosedCockpitFloor"),"cockpit possui fundo opaco independente da pista")
	check(session.get_node("DrivingEffects").wetness==0.0,"spray dos pneus suspenso até nova referência")
	check(session.cameras.cockpit.current and session.p161.hands.visible,"cockpit P16.1 com mãos e câmera ativa")
	car.driver.throttle = 0.6
	car.driver.steering = 0.3
	await frames(180)
	check(car.linear_velocity.length()>1 and car.position.is_finite(),"carro acelera com física preservada")
	check(absf(session.p161.wheel.rotation.z)>0.01,"volante P16.1 acompanha direção")
	for part: VehiclePart in car.parts:
		if part.detachable:
			car.detach_part(part)
	check(car.debris.size()==2,"duas asas destacáveis")
	for debris: RigidBody3D in car.debris:
		check(debris.has_node("P161WingGeometry"),"detrito conserva asa do P16.1")
	car.reset_to(session.track.spawn_transform())
	await frames(30)
	check(car.debris.is_empty(),"reset limpa detritos")
	for part: VehiclePart in car.parts:
		if part.detachable:
			check(part.visible and part.attached and part.has_node("P161WingGeometry"),"reset restaura asa P16.1")
	if DisplayServer.get_name()!="headless":
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/p161"))
		for cockpit: bool in [true,false]:
			session.cameras.cockpit_active = cockpit
			var camera: Camera3D = session.cameras.cockpit if cockpit else session.cameras.chase
			camera.make_current()
			await create_timer(0.5).timeout
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://build/p161/track_cockpit.png" if cockpit else "res://build/p161/track_chase.png")
	session.queue_free()
	await process_frame
	quit(0 if failures==0 else 1)
