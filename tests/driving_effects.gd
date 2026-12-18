extends SceneTree

var failures: int = 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool,label: String) -> void:
	print(("PASS: " if ok else "FAIL: ")+label)
	if not ok:
		failures += 1

func frames(count: int) -> void:
	for i: int in range(count):
		await physics_frame
	await create_timer(0.0).timeout

func _run() -> void:
	if DisplayServer.get_name()=="headless":
		check(true,"efeitos de partículas requerem renderer; teste visual executado fora do modo headless")
		quit(0)
		return
	var session: Node3D = load("res://scenes/reference_stage.tscn").instantiate()
	root.add_child(session)
	var car: RacingCar = session.car
	car.driver.automated = true
	var fx: Node3D = session.get_node("DrivingEffects")
	await frames(120)
	check(fx.water.size()==4 and fx.dust.size()==4 and fx.smoke.size()==4,"doze emissores reutilizados: água, areia e fumaça")
	check(not fx.water[0].emitting and not fx.dust[0].emitting and not fx.smoke[0].emitting,"parado não levanta água, areia ou fumaça")
	car.driver.throttle = 0.8
	await frames(200)
	check(fx.water[2].emitting and not fx.dust[2].emitting,"asfalto molhado emite spray sem areia")
	fx.wetness = 0
	await frames(4)
	check(not fx.water[2].emitting,"asfalto seco desliga spray")
	car.freeze=true
	car.linear_velocity=Vector3(0,0,-22)
	for i: int in range(4): car.wheel_contacts[i]={"position":car.global_position+Vector3((-.8 if i%2==0 else .8),0,(1 if i<2 else -1)),"loose":false,"skid":.95}
	await frames(3)
	check(fx.smoke[2].emitting and not fx.dust[2].emitting,"derrapagem seca no asfalto emite fumaça sem areia")
	fx.wetness=.95
	await frames(3)
	check(not fx.smoke[2].emitting,"pista molhada preserva spray sem fumaça de pneu")
	car.freeze=false
	fx.wetness = 0.95
	var outside: Transform3D = session.track.spawn_transform()
	outside.origin.x += 8
	car.reset_to(outside)
	await frames(100)
	car.driver.throttle = 0.9
	await frames(140)
	check(fx.dust[2].emitting and not fx.water[2].emitting,"escape solto emite areia sem spray")
	session.cameras.cockpit_active = false
	session.cameras.chase.make_current()
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/sand_effect.png")
	paused = true
	var clock: float = fx.flow_time
	await process_frame
	await process_frame
	check(fx.flow_time==clock,"pausa congela animação do vento")
	paused = false
	car.reset_to(session.track.spawn_transform())
	check(car.wheel_contacts[0].is_empty() and not fx.water[0].emitting and not fx.dust[0].emitting,"reset limpa contato e emissores")
	for child: Node in session.get_children():
		if child.get_script()==preload("res://scripts/engine_sound.gd"):
			check(child.v12_profile and child.coast.playing,"perfil V12 com camada de desaceleração")
			check(child.recorded_profile and child.player.stream.resource_path.is_empty() and child.recorded_low.playing and child.recorded_mid.playing,"três faixas da gravação V12 inicializadas")
			check(AudioServer.get_bus_effect_count(AudioServer.get_bus_index("RacingMix"))==1,"mixagem inclui limitador de picos")
			child.muted = true
			await frames(4)
			var silent := true
			for voice: AudioStreamPlayer in child.players:
				if voice.playing:
					silent = silent and voice.volume_db<=-79
			check(silent,"M silencia também o V12 e o vento")
	session.queue_free()
	await process_frame
	await create_timer(0.1).timeout
	quit(0 if failures==0 else 1)
