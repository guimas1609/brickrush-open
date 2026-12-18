extends SceneTree

var failures: int = 0

func _initialize() -> void:
	call_deferred("_run")

func check(condition: bool,label: String) -> void:
	print(("PASS: " if condition else "FAIL: ")+label)
	if not condition:
		failures += 1

func _run() -> void:
	var session: Node3D = load("res://scenes/reference_stage.tscn").instantiate()
	root.add_child(session)
	var car: RacingCar = session.car
	car.driver.automated = true
	var interior: Node3D = car.get_node("CockpitInterior")
	check(interior.top_level and interior.physics_interpolation_mode==Node.PHYSICS_INTERPOLATION_MODE_OFF,"cockpit não recebe interpolação dupla")
	check(session.cameras.cockpit.cull_mask & (1<<8) == 0,"câmera interna exclui carenagem externa")
	check(session.cameras.chase.cull_mask & (1<<8) != 0,"câmera externa mantém carroceria")
	check(session.cameras.eye_position.z+0.018<0.40,"movimento da cabeça não alcança a carenagem traseira")
	var matte := true
	for fabric: StandardMaterial3D in interior.pilot_materials:
		matte = matte and fabric.roughness>0.75 and not fabric.clearcoat_enabled
	check(matte and not interior.pilot_materials.is_empty(),"luvas e mangas usam material fosco separado do carro")
	car.driver.throttle = 0.7
	car.driver.steering = 0.3
	for i: int in range(120):
		await process_frame
	await create_timer(0.0).timeout
	var expected := car.get_global_transform_interpolated()*Transform3D(Basis.IDENTITY,Vector3(0,0,-0.25))
	check(interior.global_transform.origin.distance_to(expected.origin)<0.01,"cockpit acompanha a pose visual do carro")
	check(session.cameras.cockpit_motion.length()<0.031,"câmera preserva movimento dentro da folga segura")
	car.reset_to(session.track.spawn_transform())
	check(session.cameras.cockpit_motion.is_zero_approx(),"restaurar carro limpa deslocamento residual da câmera")
	session.queue_free()
	await process_frame
	await create_timer(0.1).timeout
	quit(0 if failures==0 else 1)
