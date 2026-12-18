extends SceneTree

var car: RacingCar
var failures: int = 0
var shifts: Array[float] = []
var clock: float = 0.0
var report: Dictionary = {}

func _initialize() -> void:
	call_deferred("run")

func frames(count: int) -> void:
	for i: int in range(count):
		await physics_frame
		clock += 1.0/120.0

func check(ok: bool, label: String) -> void:
	print(("PASS: " if ok else "FAIL: ")+label)
	if not ok: failures += 1

func reset() -> void:
	car.reset_to(Transform3D(Basis.IDENTITY,Vector3(0,0.9,0)))
	await frames(240)

func run() -> void:
	var floor_body := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2000,1,2000)
	collision.shape = box
	floor_body.add_child(collision)
	floor_body.position.y = -0.5
	root.add_child(floor_body)
	car = load("res://scenes/f1_car.tscn").instantiate()
	root.add_child(car)
	car.driver.automated = true
	car.gear_changed.connect(func(_previous: int,_current: int) -> void: shifts.append(clock))
	await reset()
	var origin := car.position
	await frames(7200)
	report.rest_displacement_m = car.position.distance_to(origin)
	check(report.rest_displacement_m<0.1,"repouso: menos de 10 cm em 60 s (%0.4f m)" % report.rest_displacement_m)
	var turns: Array[float] = []
	for direction: float in [-1.0,1.0]:
		await reset()
		car.linear_velocity = Vector3(0,0,-20)
		car.driver.steering = direction*0.25
		car.driver.throttle = 0.4
		await frames(240)
		turns.append(car.rotation.y)
		car.driver.steering = 0
		await frames(120)
		check(absf(car.steer)<0.001 and car.position.is_finite(),"direção retorna ao centro e curva permanece finita")
	check(absf(turns[0]+turns[1])<0.02 and absf(turns[0])>0.1,"curvas espelhadas preservam resposta e simetria")
	report.turn_yaw_radians = turns
	await reset()
	shifts.clear()
	car.driver.throttle = 1
	var maximum_step := 0.0
	for i: int in range(1200):
		var previous_rpm := car.engine_rpm
		await frames(1)
		maximum_step = maxf(maximum_step,absf(car.engine_rpm-previous_rpm))
	var spaced := true
	for i: int in range(1,shifts.size()):
		spaced = spaced and shifts[i]-shifts[i-1]>=car.config.shift_interval-0.02
	check(car.gear>1 and maximum_step<1000 and spaced,"motor contínuo e câmbio automático sem alternância rápida")
	report.maximum_rpm_step = maximum_step
	report.shifts_simulation_seconds = shifts.duplicate()
	car.driver.throttle = 0
	car.driver.brake = 1
	await frames(240)
	check(car.engine_rpm>=car.config.idle_rpm and car.engine_rpm<=car.config.redline_rpm,"desaceleração mantém RPM nos limites")
	await reset()
	car.linear_velocity = Vector3(0,0,-55.5556)
	car.driver.throttle = 0.8
	car.driver.steering = 1
	var peak_slip := 0.0
	for i: int in range(120):
		await frames(1)
		peak_slip = maxf(peak_slip,car.tire_slip)
	check(peak_slip>0.1,"curva excessiva em alta velocidade ainda perde aderência")
	report.excessive_corner_peak_slip = peak_slip
	car.reset_to(Transform3D(Basis.IDENTITY,Vector3(0,30,0)))
	await frames(3)
	car.linear_velocity = Vector3(5,0,-25)
	car.angular_velocity = Vector3(0,1,0)
	await frames(3)
	check(car.grounded_wheels==0 and car.stability_torque==0,"assistência não aplica torque no ar")
	car.reset_to(Transform3D(Basis.IDENTITY,Vector3(0,0.9,0)))
	check(car.gear==1 and car.engine_load==0 and car.engine_rpm==car.config.idle_rpm,"restauração limpa transmissão e carga")
	report.failures = failures
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build"))
	var file:=FileAccess.open("res://build/stability_engine_report.json",FileAccess.WRITE)
	file.store_string(JSON.stringify(report,"  "))
	car.queue_free()
	await process_frame
	quit(0 if failures==0 else 1)
