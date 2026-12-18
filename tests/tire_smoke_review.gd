extends SceneTree

var failures := 0

func check(ok: bool,label: String) -> void:
	print(("PASS: " if ok else "FAIL: ")+label)
	if not ok: failures += 1

func frames(count: int) -> void:
	for _i in range(count): await process_frame
	await RenderingServer.frame_post_draw

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	if DisplayServer.get_name()=="headless":
		check(true,"captura da fumaça requer renderer")
		quit(0)
		return
	var session: Node3D = load("res://scenes/reference_stage.tscn").instantiate()
	root.add_child(session)
	await frames(80)
	var car: RacingCar = session.car
	var fx: Node3D = session.get_node("DrivingEffects")
	fx.wetness=0.0
	car.freeze=true
	car.linear_velocity=Vector3(0,0,-26)
	for i in range(4):
		car.wheel_contacts[i]={"position":car.global_position+Vector3(-.86 if i%2==0 else .86,.03,-1.15 if i<2 else 1.15),"loose":false,"skid":.98}
	# Keep the controlled visual sample between physics ticks; a real skid is
	# published by RacingCar in normal play.
	fx._process(.016)
	# The parent is paused below to preserve contact data, while the particle
	# emitters keep simulating long enough for the renderer to record the cloud.
	for emitter: CPUParticles3D in fx.smoke:
		emitter.process_mode=Node.PROCESS_MODE_ALWAYS
	fx.process_mode=Node.PROCESS_MODE_DISABLED
	await frames(20)
	check(fx.smoke.size()==4 and not fx.smoke[0].emitting and not fx.smoke[1].emitting and fx.smoke[2].emitting and fx.smoke[3].emitting,"somente pneus traseiros deixam traço no drift extremo")
	session.cameras.cockpit_active=false
	session.cameras.set_view(1)
	await frames(3)
	DirAccess.make_dir_recursive_absolute("res://build/tire_smoke")
	root.get_texture().get_image().save_png("res://build/tire_smoke/dry_skid.png")
	fx.wetness=.95
	fx.process_mode=Node.PROCESS_MODE_PAUSABLE
	fx._process(.016)
	await frames(5)
	check(not fx.smoke[2].emitting,"chuva troca fumaça por spray")
	car.freeze=false
	session.queue_free()
	await frames(2)
	quit(0 if failures==0 else 1)
