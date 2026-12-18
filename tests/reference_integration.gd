extends SceneTree

var failures: int = 0

func _initialize() -> void:
	call_deferred("_run")

func check(condition: bool, label: String) -> void:
	print(("PASS: " if condition else "FAIL: ")+label)
	if not condition:
		failures += 1

func frames(count: int) -> void:
	for i: int in range(count):
		await physics_frame

func _run() -> void:
	var session: Node3D = load("res://scenes/reference_stage.tscn").instantiate()
	root.add_child(session)
	var car: RacingCar = session.car
	car.driver.automated = true
	await frames(120)
	var interior: Node3D = car.get_node("CockpitInterior")
	check(interior.dashboard_view.get_child_count() == 1,"painel integrado ao volante")
	check(session.cameras.cockpit.current,"cena inicia com visão do piloto")
	car.driver.throttle = 0.5
	car.driver.steering = 0.5
	await frames(120)
	check(absf(interior.wheel.rotation.z)>0.05,"volante detalhado acompanha a direção")
	for i: int in range(2):
		var side := -1.0 if i == 0 else 1.0
		var wrist: Vector3 = interior.arms[i].transform*Vector3(0,0.45,0)
		var hand: Vector3 = interior.wheel.transform*Vector3(side*0.32,-0.02,0.105)
		check(wrist.distance_to(hand)<0.01,"braço %d acompanha a mão ao esterçar" % i)
	var front: VehiclePart
	for part: VehiclePart in car.parts:
		if part.part_id == "front_wing":
			front = part
	car.detach_part(front)
	check(car.debris.size()==1 and car.debris[0].has_node("BrickGeometry"),"asa solta conserva a geometria de peças")
	car.reset_to(session.track.spawn_transform())
	await frames(120)
	check(car.debris.is_empty() and front.visible and front.attached,"reset restaura carro detalhado")
	var asphalt: MeshInstance3D = session.track.get_node("Generated/Asphalt").get_child(0)
	check(asphalt.material_override.get_shader_parameter("wetness")>0.9,"material de asfalto molhado aplicado")
	paused = true
	var angle: float = interior.wheel.rotation.z
	await process_frame
	await process_frame
	check(is_equal_approx(angle,interior.wheel.rotation.z),"pausa interrompe o cockpit detalhado")
	paused = false
	session.queue_free()
	await process_frame
	await create_timer(0.1).timeout
	print("Referência: %d falhas" % failures)
	quit(0 if failures == 0 else 1)
