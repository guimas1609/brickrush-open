extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func frames(count: int) -> void:
	for i: int in range(count):
		await physics_frame

func stopping_run(car: RacingCar, settings: VehicleConfig, pedal_rate: float) -> Dictionary:
	car.config = settings
	car.reset_to(Transform3D(Basis.IDENTITY,Vector3(-43,0.82,100)))
	await frames(120)
	car.linear_velocity = Vector3(0,0,-20)
	car.driver.brake = 0.0
	var origin := car.position
	var count: int = 0
	while count < 1200:
		car.driver.brake = move_toward(car.driver.brake,1.0,pedal_rate/120.0)
		await physics_frame
		count += 1
		if car.linear_velocity.length() < 0.3:
			break
	return {"distance":origin.distance_to(car.position),"seconds":float(count)/120.0,"stopped":count<1200,"yaw":absf(car.rotation.y)}

func _run() -> void:
	var session: Node3D = load("res://scenes/test_area.tscn").instantiate()
	root.add_child(session)
	await frames(2)
	var car: RacingCar = session.car
	car.driver.automated = true
	var upgraded := car.config.duplicate() as VehicleConfig
	var original := upgraded.duplicate() as VehicleConfig
	original.brake_force = 18000
	original.front_brake_bias = 0.5
	original.brake_response = 1600
	var before: Dictionary = await stopping_run(car,original,4.0)
	var after: Dictionary = await stopping_run(car,upgraded,car.driver.brake_rise_rate)
	print("72 km/h — anterior: ",before," atualizado: ",after)
	var passed: bool = before.stopped and after.stopped and after.distance < before.distance*0.95 and after.yaw < 0.05
	print("PASS: distância de frenagem reduzida e estabilidade em reta" if passed else "FAIL: frenagem")
	session.queue_free()
	await process_frame
	quit(0 if passed else 1)
