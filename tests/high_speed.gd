extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func frames(count: int) -> void:
	for i: int in range(count):
		await physics_frame

func _run() -> void:
	var session: Node3D = load("res://scenes/main.tscn").instantiate()
	root.add_child(session)
	var car: RacingCar = session.car
	car.driver.automated = true
	car.reset_to(Transform3D(Basis.IDENTITY,Vector3(-43,0.82,70)))
	await frames(120)
	# Model a 90 km/h corner exit; acceleration occurs through real tire forces.
	car.linear_velocity = Vector3(0,0,-25)
	car.driver.throttle = 1
	var peak := 0.0
	var steps := 0
	while car.position.z> -73 and steps<1800:
		await physics_frame
		peak = maxf(peak,car.linear_velocity.length()*3.6)
		steps += 1
		if peak>=200:
			break
	var reached := peak>=200 and car.position.is_finite() and absf(car.position.x+43)<0.5
	print("Straight peak km/h=",peak," seconds=",steps/120.0," distance=",70-car.position.z)
	print("PASS: 200 km/h na reta, sem alterar velocímetro" if reached else "FAIL: 200 km/h na reta")
	# Braking is checked separately on open asphalt, so a corner/barrier
	# cannot produce a false positive by stopping the vehicle.
	session.queue_free()
	await process_frame
	session = load("res://scenes/test_area.tscn").instantiate()
	root.add_child(session)
	car = session.car
	car.driver.automated = true
	car.reset_to(Transform3D(Basis.IDENTITY,Vector3(-43,0.82,100)))
	await frames(120)
	car.linear_velocity = Vector3(0,0,-200.0/3.6)
	car.driver.brake = 1
	var brake_steps := 0
	while car.linear_velocity.length()>0.5 and brake_steps<720:
		await physics_frame
		brake_steps += 1
	car.driver.brake = 0
	var braking := car.linear_velocity.length()<0.5 and car.position.z> -150 and not car.reversing
	print("Open asphalt braking: km/h=",car.linear_velocity.length()*3.6," distance=",100-car.position.z," seconds=",brake_steps/120.0)
	print("PASS: freios reduzem velocidade após 200 km/h" if braking else "FAIL: freios em alta velocidade")
	session.queue_free()
	await process_frame
	quit(0 if reached and braking else 1)
