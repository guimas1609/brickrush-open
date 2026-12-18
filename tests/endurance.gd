extends SceneTree

# Integration driver for three real laps. It does not replace a human handling review.
var session: Node3D
var car: RacingCar
var seconds: float = 0
var nearest: int = 0
var finished: bool = false

func _initialize() -> void:
	call_deferred("_start")

func _start() -> void:
	var scene := "res://scenes/reference_stage.tscn" if "--reference" in OS.get_cmdline_user_args() else "res://scenes/main.tscn"
	session = load(scene).instantiate()
	root.add_child(session)
	car = session.car
	car.driver.automated = true
	physics_frame.connect(_drive)

func _drive() -> void:
	if finished:
		return
	seconds += 1.0 / 120.0
	var points: PackedVector3Array = session.track.points
	var best_distance: float = INF
	for i: int in range(points.size()):
		var distance := car.position.distance_squared_to(points[i])
		if distance < best_distance:
			best_distance = distance
			nearest = i
	var target := points[(nearest + 3) % points.size()]
	var local := car.global_basis.inverse() * (target - car.position)
	var error := atan2(-local.x, -local.z)
	car.driver.steering = clampf(error * 4.0, -1.0, 1.0)
	var speed := car.linear_velocity.length()
	car.driver.throttle = clampf((15.0 - speed) * 0.3, 0.0, 0.7)
	car.driver.brake = clampf((speed - 16.0) * 0.3, 0.0, 1.0)
	if not car.position.is_finite() or car.position.y < -2 or speed > 100:
		_fail("Instabilidade na pilotagem automatizada")
	elif seconds > 240:
		_fail("Tempo limite sem completar três voltas: %d voltas" % session.lap)
	elif session.lap >= 3:
		finished = true
		print("PASS: três voltas físicas em %.2f segundos" % seconds)
		call_deferred("_finish", 0)

func _fail(reason: String) -> void:
	finished = true
	push_error(reason)
	call_deferred("_finish", 1)

func _finish(code: int) -> void:
	session.queue_free()
	await process_frame
	quit(code)
