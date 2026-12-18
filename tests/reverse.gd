extends SceneTree

var failures: int = 0

func _initialize() -> void:
	call_deferred("_run")

func frames(count: int) -> void:
	for i: int in range(count):
		await physics_frame

func check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: ", label)
	else:
		push_error("FAIL: " + label)
		failures += 1

func _run() -> void:
	var session: Node3D = load("res://scenes/test_area.tscn").instantiate()
	root.add_child(session)
	await frames(120)
	var car: RacingCar = session.car
	car.driver.automated = true
	car.driver.throttle = 0.7
	await frames(240)
	check(car.linear_velocity.dot(-car.global_basis.z) > 5.0, "aceleração para frente preservada")
	car.driver.throttle = 0
	car.driver.brake = 1
	await frames(30)
	check(not car.reversing, "S freia sem engatar ré em movimento")
	await frames(690)
	check(car.reversing and car.gear == -1, "S mantido engata ré após parar")
	var backward_speed := car.linear_velocity.dot(-car.global_basis.z)
	check(backward_speed < -1.0 and backward_speed > -car.config.reverse_maximum_speed - 0.5, "ré limitada a velocidade de manobra")
	car.driver.brake = 0
	await frames(30)
	check(car.reversing, "soltar S não troca marcha em movimento")
	car.driver.throttle = 1
	await frames(10)
	check(car.reversing, "W primeiro freia ao recuar")
	await frames(710)
	check(not car.reversing and car.linear_velocity.dot(-car.global_basis.z) > 3.0, "W retoma avanço após parar")
	car.reset_to(session.track.spawn_transform())
	await frames(120)
	car.driver.brake = 1
	await frames(15)
	check(not car.reversing, "toque breve no freio não engata ré")
	car.driver.throttle = 1
	await frames(120)
	check(not car.reversing and car.linear_velocity.length() < 0.5, "W e S juntos mantêm frenagem")
	car.driver.throttle = 0
	await frames(240)
	car.reset_to(session.track.spawn_transform())
	await frames(2)
	check(not car.reversing and car.gear == 1, "reset restaura marcha para frente")
	print("Ré: %d falhas" % failures)
	session.queue_free()
	await process_frame
	quit(0 if failures == 0 else 1)
