extends SceneTree
var failures:=0
func _initialize(): call_deferred("run")
func check(ok: bool,label: String):
	print(("PASS " if ok else "FAIL ")+label)
	if not ok: failures+=1
func frames(n: int):
	for i in range(n): await physics_frame
func run():
	var session=load("res://scenes/b22_l13_track.tscn").instantiate()
	root.add_child(session)
	session.weather_index=1
	session.start_session("B22",false)
	check(session.assembly.identity.prototype_name=="B22" and session.opponent_assembly.identity.prototype_name=="L13","seleção B22/L13 na pista original")
	var car: RacingCar=session.car
	var model=session.assembly.model
	var fx=model.exhaust
	check(fx.car==car and model.rear_flag.car==car,"efeitos e bandeira vinculados ao veículo real")
	check(is_equal_approx(car.geometry_length_scale,1.12) and is_equal_approx(session.opponent.geometry_length_scale,1.12),"mesma geometria e entre-eixos da base")
	var ai:=PrototypeAI.new()
	ai.car=car
	ai.other=session.opponent
	ai.track=session.track
	session.add_child(ai)
	var peak:=0.0
	var max_bend:=0.0
	var finite:=true
	for i in range(2400):
		await physics_frame
		peak=maxf(peak,car.linear_velocity.length())
		max_bend=maxf(max_bend,model.rear_flag.bend.length())
		for point: Vector3 in model.rear_flag.points: finite=finite and point.is_finite()
	check(peak>10 and fx.pulse_count>0,"aceleração real aciona escapamentos")
	check(finite and max_bend>.005 and max_bend<.2,"bandeira permanece estável com vento e aceleração")
	check(car.debris.is_empty() and session.opponent.debris.is_empty(),"acessórios não causam danos durante condução")
	ai.set_physics_process(false)
	car.driver.throttle=0
	car.driver.brake=1
	var previous_pulses: int=fx.pulse_count
	car.gear=4
	car.shift_cooldown=0
	car._update_engine(10,0,.01)
	check(car.gear==3 and fx.pulse_count==previous_pulses+1,"redução de marcha real dispara pulso de faíscas")
	car.reset_to(session.track.spawn_transform())
	await frames(2)
	check(fx.burst==0 and not fx.sparks[0].emitting,"recuperação desliga faíscas")
	check(model.rear_flag.bend.length()<.1,"recuperação estabiliza haste")
	print("DRIVE peak_kmh=",peak*3.6," flag_bend=",max_bend," pulses=",fx.pulse_count)
	session.queue_free()
	await process_frame
	var cristo=load("res://scenes/cristo_technic.tscn").instantiate()
	root.add_child(cristo)
	check(cristo.roster.size()>=5 and cristo.car_picker.item_count==cristo.roster.size(),"cinco carros disponíveis, incluindo B22 e L13, no menu do Cristo")
	cristo.start_session(0,3)
	await frames(150)
	check(cristo.assembly.identity.prototype_name=="L13" and cristo.car.grounded_wheels>=3,"L13 inicia no Cristo com pneus no piso")
	print("B22_L13_INTEGRATION failures=",failures)
	quit(1 if failures else 0)


