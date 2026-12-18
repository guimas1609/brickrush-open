extends SceneTree

func _initialize() -> void: call_deferred("review")

func review() -> void:
	var car = load("res://scripts/car.gd").new()
	root.add_child(car)
	car.driver.automated = true
	car.freeze = true
	car.driver.throttle = 1.0
	var idle: float = car.engine_rpm
	for i in 120: car._physics_process(1.0 / 120.0)
	assert(car.engine_rpm == idle)
	car.start_rev_enabled = true
	var pose: Transform3D = car.global_transform
	for i in 120: car._physics_process(1.0 / 120.0)
	assert(car.engine_rpm > idle + 1000.0)
	assert(car.engine_load > .9 and car.gear == 1 and car.global_transform == pose and car.freeze)
	car.driver.throttle = 0.0
	for i in 120: car._physics_process(1.0 / 120.0)
	assert(car.engine_rpm < idle + 100.0)
	car.start_rev_enabled = false
	car.freeze = false
	print("START REV REVIEW PASSED")
	car.free()
	quit()
