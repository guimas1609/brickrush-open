extends SceneTree
var failures := 0
func _initialize(): call_deferred("run")
func check(ok: bool,label: String):
	print(("PASS " if ok else "FAIL ")+label)
	if not ok: failures += 1
func physics(n: int):
	for i in range(n): await physics_frame
func run():
	for selection in [0,1]:
		var session = load("res://scenes/cristo_technic.tscn").instantiate()
		root.add_child(session)
		session.start_session(0,selection)
		var car: RacingCar = session.car
		var model: Node3D = session.assembly.model
		var label: String = session.roster[selection].prototype_name
		car.driver.automated = true
		check(is_equal_approx(car.wheel_positions[2].z-car.wheel_positions[0].z,2.8*1.12),label+" entre-eixos físico +12%")
		check(is_equal_approx(car.wheel_positions[0].x,-.87) and is_equal_approx(car.config.wheel_radius,.34),label+" bitola e raio preservados")
		check(is_equal_approx(model.get_node("FixedBodywork").scale.z,1.12),label+" carroceria alongada")
		for rotor in car.wheel_rotors:
			check(rotor.get_child_count()>0 and rotor.get_child(0).position.is_zero_approx(),label+" roda vinculada ao contato físico")
		var wing: VehiclePart
		for part in car.parts:
			if part.part_id=="front_wing": wing=part
		check(is_equal_approx(wing.get_child(0).scale.z,.85*1.12),label+" asa conserva proporções após montagem")
		var ai := PrototypeAI.new()
		ai.car = car
		ai.track = session.track
		session.add_child(ai)
		var peak := 0.0
		var air := 0
		for i in range(24000):
			await physics_frame
			peak = maxf(peak,car.linear_velocity.length()*3.6)
			if car.grounded_wheels==0: air += 1
			if ai.completed_circuits>0: break
		check(ai.completed_circuits>0,label+" volta completa incluindo espiral e curvas")
		check(ai.recovery_count==0 and session.recovery_count==0,label+" volta sem recuperação automática")
		check(car.debris.is_empty(),label+" integridade após volta")
		print("DRIVE ",label," peak_kmh=",peak," air_frames=",air)
		ai.queue_free()
		await process_frame
		car.driver.throttle=0
		car.driver.steering=0
		car.driver.brake=1
		var initial := car.linear_velocity.length()
		await physics(120)
		check(car.linear_velocity.length()<initial*.65,label+" frenagem reduz velocidade")
		car.driver.brake=0
		car.detach_part(wing)
		await physics(2)
		check(not wing.attached and car.debris.size()==1,label+" asa destacável funcional")
		car.reset_to(session.track.spawn_transform())
		await physics(150)
		check(car.grounded_wheels>=3,label+" suspensão estabiliza após recuperação")
		session.queue_free()
		await process_frame
	# Identities from previous generations must not inherit the new dimensions.
	check(is_equal_approx(load("res://resources/p163_identity.tres").length_scale,1.0),"P16.3 mantém geometria anterior")
	check(is_equal_approx(load("res://resources/c192_identity.tres").length_scale,1.0),"C19.2 mantém geometria anterior")
	print("TECHNIC4_INTEGRATION failures=",failures)
	quit(1 if failures else 0)
