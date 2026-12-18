extends SceneTree
func _initialize() -> void:
	call_deferred("run")
func frames(n: int) -> void:
	for i: int in range(n): await physics_frame
func run() -> void:
	var session: Node3D = load("res://scenes/reference_stage.tscn").instantiate()
	root.add_child(session)
	var car: RacingCar = session.car
	car.driver.automated = true
	var results: Array = []
	for angle: float in [0.0, 0.01, -0.01]:
		car.reset_to(Transform3D(Basis.IDENTITY, Vector3(-43,0.82,70)))
		car.driver.throttle = 0
		await frames(240)
		car.rotation.y = angle
		car.linear_velocity = Vector3(0,0,-25)
		car.driver.throttle = 1
		await frames(360)
		results.append({"initial_yaw_deg":rad_to_deg(angle),"offset_x_m":car.position.x+43,"final_yaw_deg":rad_to_deg(car.rotation.y),"speed_kmh":car.linear_velocity.length()*3.6,"finite":car.position.is_finite()})
	print("TRACK_REPORT ",JSON.stringify(results))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build"))
	var f:=FileAccess.open("res://build/stability_track_report.json",FileAccess.WRITE)
	f.store_string(JSON.stringify(results,"  "))
	session.queue_free()
	await process_frame
	var passed := true
	for result: Dictionary in results:
		passed = passed and result.finite and absf(result.offset_x_m)<1.95 and absf(result.final_yaw_deg)<=maxf(0.001,absf(result.initial_yaw_deg))
	print("PASS: desvio reduzido em pelo menos 50%, sem amplificação angular" if passed else "FAIL: estabilidade na reta")
	quit(0 if passed else 1)


