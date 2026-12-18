extends SceneTree
var failures := 0
func check(ok: bool, label: String) -> void:
	print(("PASS: " if ok else "FAIL: ") + label)
	if not ok: failures += 1
func _initialize() -> void: call_deferred("run")
func run() -> void:
	if DisplayServer.get_name() == "headless": quit(); return
	var session: Node3D = load("res://scenes/reference_stage.tscn").instantiate()
	root.add_child(session)
	for _i in range(80): await process_frame
	var fx: Node3D = session.get_node("DrivingEffects")
	fx.wetness = 0.0
	var car: RacingCar = session.car
	car.freeze = true; car.linear_velocity = Vector3(0, 0, -26)
	for i in range(4): car.wheel_contacts[i] = {"position":car.global_position,"loose":false,"skid":.72}
	fx._process(.016)
	check(fx.smoke.all(func(emitter: CPUParticles3D): return not emitter.emitting), "frenagem e correção normais não têm fumaça")
	for i in range(4): car.wheel_contacts[i] = {"position":car.global_position,"loose":false,"skid":.995}
	car.linear_velocity = Vector3(0, 0, -34)
	fx._process(.016)
	check(not fx.smoke[0].emitting and not fx.smoke[1].emitting and fx.smoke[2].emitting and fx.smoke[3].emitting, "drift extremo mostra apenas traço traseiro")
	fx.wetness = .95; fx._process(.016)
	check(fx.smoke.all(func(emitter: CPUParticles3D): return not emitter.emitting), "chuva mantém spray sem fumaça")
	session.queue_free(); await process_frame
	quit(1 if failures else 0)
