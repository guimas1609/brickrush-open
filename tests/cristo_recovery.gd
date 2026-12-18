extends SceneTree
var failures := 0
func _initialize(): call_deferred("run")
func check(ok: bool,label: String):
	print(("PASS " if ok else "FAIL ")+label)
	if not ok: failures += 1
func physics(n: int):
	for i in range(n): await physics_frame
func frames(n: int):
	for i in range(n): await process_frame
func key(pressed: bool):
	var event := InputEventKey.new()
	event.physical_keycode = KEY_R
	event.pressed = pressed
	Input.parse_input_event(event)
func run():
	var session = load("res://scenes/cristo_technic.tscn").instantiate()
	root.add_child(session)
	session.start_session(0)
	session.car.driver.automated = true
	await physics(150)
	var track = session.track
	var max_bank := 0.0
	var max_delta := 0.0
	for i in range(track.points.size()):
		max_bank = maxf(max_bank,absf(track.road_banks[i]))
		max_delta = maxf(max_delta,absf(track.road_banks[i]-track.road_banks[(i+1)%track.points.size()]))
	check(max_bank>deg_to_rad(2) and max_bank<=deg_to_rad(5.01),"inclinação da espiral entre 2 e 5 graus")
	check(max_delta<deg_to_rad(1),"entrada e saída da inclinação graduais")
	var misses := 0
	var blocked := 0
	var space: PhysicsDirectSpaceState3D = session.get_world_3d().direct_space_state
	for i in range(track.points.size()):
		for lane: float in [-6.4,0.0,6.4]:
			var point: Vector3 = track.points[i]+track.road_sides[i]*lane
			var ray := PhysicsRayQueryParameters3D.create(point+Vector3.UP*2,point-Vector3.UP*2,1)
			if space.intersect_ray(ray).is_empty(): misses += 1
			var clearance := PhysicsRayQueryParameters3D.create(point+Vector3.UP*.1,point+Vector3.UP*3.5,1)
			var hit := space.intersect_ray(clearance)
			if not hit.is_empty():
				blocked += 1
				if blocked<8: print("BLOCK index=",i," lane=",lane," at=",point," hit=",hit.position," collider=",hit.collider.name)
	check(misses==0,"piso contínuo no centro e nas duas faixas laterais")
	check(blocked==0,"três faixas sem colisões acima do piso")
	var sample = load("res://scripts/cristo_track.gd").new()
	sample.art.support(sample,Vector3(0,24.3,0),Vector3.RIGHT,Vector3.FORWARD)
	var topmost := 0.0
	for batch_key in sample.batches:
		if batch_key.begins_with("pin"): continue
		for transform: Transform3D in sample.batches[batch_key].transforms:
			for x: float in [-.5,.5]:
				for y: float in [-.5,.5]:
					for z: float in [-.5,.5]:
						topmost = maxf(topmost,(transform*Vector3(x,y,z)).y)
	check(topmost<24.8,"travessas das torres terminam abaixo do piso")
	sample.free()
	for index: int in [track.spiral_entry,track.spiral_exit]:
		session.car.reset_to(track.road_transform(index))
		await physics(180)
		check(absf(track.points[session.last_safe_index].y-track.points[index].y)<3,"memória de trecho seguro distingue os níveis sobrepostos")
		var safe: int = session.last_safe_index
		var count: int = session.recovery_count
		session.lap_running = true
		session.expected_checkpoint = 3
		session.best = 50
		key(true)
		await frames(2)
		key(false)
		await physics(70)
		check(session.recovery_count==count+1,"tecla R aciona uma recuperação")
		check(session.car.position.distance_to(track.points[safe])<20,"recuperação próxima do trecho seguro")
		check(not session.lap_running and session.expected_checkpoint==0 and session.best==50,"recuperação invalida a volta e preserva o melhor tempo")
		check(absf(session.car.position.y-track.points[index].y)<4,"recuperação permanece no nível correto da espiral")
		await physics(130)
	var safe: int = session.last_safe_index
	var count: int = session.recovery_count
	var fallen: Transform3D = track.road_transform(safe)
	fallen.origin.y -= 12
	session.car.reset_to(fallen)
	await physics(100)
	check(session.recovery_count==count+1 and session.car.position.y>90,"queda sob a ponte superior recupera antes de chegar ao mar")
	await physics(140)
	count = session.recovery_count
	paused = true
	key(true)
	await frames(3)
	key(false)
	check(session.recovery_count==count,"R não recupera com o jogo pausado")
	paused = false
	await frames(3)
	DriverInput.bind_gamepad(90)
	count = session.recovery_count
	var button := InputEventJoypadButton.new()
	button.device = 90
	button.button_index = JOY_BUTTON_Y
	button.pressed = true
	Input.parse_input_event(button)
	Input.flush_buffered_events()
	await frames(2)
	button = button.duplicate()
	button.pressed = false
	Input.parse_input_event(button)
	Input.flush_buffered_events()
	await physics(70)
	check(session.recovery_count==count+1,"botão Y sintético recupera no trecho seguro")
	DriverInput.bind_gamepad(-1)
	print("STAGE3 failures=",failures," bank_degrees=",rad_to_deg(max_bank)," bank_delta_degrees=",rad_to_deg(max_delta))
	quit(1 if failures else 0)


