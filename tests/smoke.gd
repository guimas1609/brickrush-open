extends SceneTree

var failures: int = 0

func _initialize() -> void:
	call_deferred("_run")

func check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: ", label)
	else:
		push_error("FAIL: " + label)
		failures += 1

func frames(count: int) -> void:
	for i: int in range(count):
		await physics_frame

func _run() -> void:
	var scene := "res://scenes/reference_stage.tscn" if "--reference" in OS.get_cmdline_user_args() else "res://scenes/main.tscn"
	var session: Node3D = load(scene).instantiate()
	root.add_child(session)
	await frames(5)
	var car: RacingCar = session.car
	car.driver.automated = true
	await frames(7200)
	check(car.position.y > 0.25 and car.position.y < 1.2, "suspensão sustenta o carro por 60 segundos")
	check(car.linear_velocity.length() < 0.5, "repouso estável")
	check(car.angular_velocity.length() < 0.2, "sem rotação espontânea em repouso")
	check(session.track.length_m > 550 and session.track.length_m < 650, "circuito de aproximadamente 600 metros")
	car.driver.throttle = 0.65
	await frames(240)
	var speed := car.linear_velocity.length()
	check(speed > 5, "motor acelera o carro")
	car.driver.throttle = 0
	car.driver.brake = 1
	await frames(240)
	check(car.linear_velocity.length() < speed * 0.5, "freio reduz velocidade")
	car.driver.brake = 0
	car.driver.steering = 1
	await frames(1)
	check(car.steer > 0 and car.steer < car.config.steering_angle, "direção progressiva")
	car.driver.steering = 0
	await frames(120)
	check(absf(car.steer) < 0.01, "direção retorna ao centro")
	var front: VehiclePart
	var rear: VehiclePart
	for part: VehiclePart in car.parts:
		if part.part_id == "front_wing":
			front = part
		if part.part_id == "rear_wing":
			rear = part
	car.detach_part(front)
	car.detach_part(front)
	check(car.debris.size() == 1 and not front.attached and rear.attached, "desprendimento único e independente das asas")
	check(car.debris[0].collision_mask == 1, "detrito não colide com carro nem suspensão")
	car.detach_part(rear)
	check(car.debris.size() == 2 and not rear.attached, "asa traseira também desprende")
	session._reset()
	await frames(5)
	check(car.debris.is_empty() and front.attached and rear.attached, "reset restaura asas e limpa detritos")
	check(car.linear_velocity.length() < 1.0, "reset limpa velocidade")
	check(not session.lap_running, "reset invalida volta")
	# Test timing independently of driving, including cuts and wrong-way crossings.
	session._on_checkpoint(0, true)
	session._on_checkpoint(2, true)
	check(not session.lap_running and session.lap == 0, "checkpoint omitido invalida volta")
	session._on_checkpoint(0, true)
	session._on_checkpoint(1, false)
	check(not session.lap_running, "sentido contrário invalida volta")
	for i: int in range(3):
		session._on_checkpoint(0, true)
		for checkpoint: int in range(1, 5):
			session._on_checkpoint(checkpoint, true)
		session._on_checkpoint(0, true)
	check(session.lap == 3, "sequência de três voltas contabilizada")
	check(not session.track.is_on_circuit(Vector3.ZERO), "atalho pelo centro é detectado")
	check(session.track.is_on_circuit(Vector3(-43, 0, 0)), "reta é reconhecida como pista")
	print("Resultado: %d falhas" % failures)
	session.queue_free()
	await process_frame
	quit(0 if failures == 0 else 1)
