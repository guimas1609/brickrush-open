extends SceneTree

var failures := 0

func check(ok: bool,label: String) -> void:
	print(("PASS: " if ok else "FAIL: ")+label)
	if not ok: failures += 1

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var session: Node3D = load("res://scenes/cristo_technic.tscn").instantiate()
	root.add_child(session)
	session.start_session(0,5,-1)
	var track: RacingTrack = session.track
	var index: int = track.spiral_entry + 32
	var pose: Transform3D = track.road_transform(index)
	var car: RacingCar = session.car
	car.reset_to(pose)
	for _frame in range(180): await physics_frame
	car.linear_velocity = Vector3.ZERO
	car.angular_velocity = Vector3.ZERO
	car.driver.throttle = 0
	car.driver.brake = 0
	car.driver.steering = 0
	var parked_at := car.global_position
	for _frame in range(480): await physics_frame
	var drift := car.global_position.distance_to(parked_at)
	check(track.road_banks[index] < deg_to_rad(-2.0),"amostra usa uma curva inclinada")
	check(drift < .22 and car.linear_velocity.length() < .16,"carro parado não desliza lateralmente na descida")
	session.queue_free()
	await process_frame
	quit(1 if failures else 0)
