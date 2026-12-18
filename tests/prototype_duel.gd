extends SceneTree

var failures: int = 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, description: String) -> void:
	print(("PASS: " if ok else "FAIL: ")+description)
	if not ok:
		failures += 1

func frames(count: int) -> void:
	for i: int in range(count):
		await physics_frame

func session_for(identity_name: String, split: bool) -> Node3D:
	var session: Node3D = load("res://scenes/prototype_duel.tscn").instantiate()
	root.add_child(session)
	session.start_session(identity_name,split)
	return session

func run() -> void:
	for identity_name: String in ["P16.1","C19.1"]:
		var session := session_for(identity_name,false)
		var car: RacingCar = session.car
		var opponent: RacingCar = session.opponent
		car.driver.automated = true
		session.ai.set_physics_process(false)
		await frames(120)
		check(session.assembly.identity.prototype_name==identity_name and session.opponent_assembly.identity.prototype_name!=identity_name,"escolha "+identity_name+" e identidade oposta")
		check(car.position.distance_to(opponent.position)>5,"largada separada")
		check(car.collision_mask==3 and opponent.collision_mask==3,"colisão entre os carros habilitada")
		check(not car.build_default_visuals and not opponent.build_default_visuals and not car.has_node("Halo"),"sem carro antigo oculto ou halo duplicado")
		var primary: Material = session.p161.mat(session.p161.RED)
		var other_primary: Material = session.opponent_assembly.model.mat(session.p161.RED)
		check(primary!=other_primary and primary.albedo_color!=other_primary.albedo_color,"materiais e cores independentes")
		var accent: Material = session.p161.mat(session.p161.GOLD)
		check(accent.metallic==0 if identity_name=="C19.1" else accent.metallic>0.5,"laranja é pintura e dourado é metal")
		var before: int = session.expected_checkpoint
		session.track.checkpoint_crossed_by.emit(opponent,0,true)
		check(session.expected_checkpoint==before,"IA não altera checkpoints do jogador")
		session.track.checkpoint_crossed_by.emit(car,0,true)
		check(session.expected_checkpoint==1,"checkpoint do jogador identificado")
		for view: int in range(3):
			session.cameras.set_view(view)
			await process_frame
			check([session.cameras.cockpit,session.cameras.chase,session.cameras.distant][view].current,"câmera %d ativa" % view)
		var other_pose: Transform3D = opponent.transform
		session._reset()
		check(opponent.transform.is_equal_approx(other_pose),"R restaura somente jogador")
		car.reset_to(Transform3D(Basis.IDENTITY,Vector3(-43,0.82,0)))
		opponent.reset_to(Transform3D(Basis.IDENTITY,Vector3(-43,0.82,-12)))
		await frames(90)
		car.linear_velocity = Vector3.ZERO
		opponent.linear_velocity = Vector3(0,0,-15)
		session.ai.other = car
		opponent.reset_to(Transform3D(Basis.IDENTITY,Vector3(-43,0.82,12)))
		await frames(3)
		opponent.linear_velocity = Vector3(0,0,-15)
		session.ai._physics_process(1.0/120.0)
		check(opponent.driver.brake>0 and session.ai.target_speed<15,"IA freia atrás de carro parado")
		var player_pose: Transform3D = car.transform
		session.ai.recover()
		await frames(3)
		check(opponent.position.distance_to(car.position)>=10 and car.position.distance_to(player_pose.origin)<0.5,"recuperação da IA respeita distância do jogador")
		car.reset_to(Transform3D(Basis.IDENTITY,Vector3(-43,0.82,0)))
		opponent.reset_to(Transform3D(Basis.IDENTITY,Vector3(-43,0.82,-4.8)))
		await frames(90)
		opponent.freeze = true
		opponent.driver.throttle = 0
		opponent.driver.brake = 0
		car.driver.throttle = 0
		car.driver.brake = 0
		car.linear_velocity = Vector3(0,0,-10)
		await frames(120)
		check(car.position.z>-4.5 and car.linear_velocity.length()<8,"colisão física impede atravessar o outro carro")
		opponent.freeze = false
		var rig: Node = session.get_node("EnvironmentLighting")
		var shadows_ok := true
		for sample: int in range(150):
			rig._process(1.0/60.0)
			var active := 0
			for light: SpotLight3D in rig.lamps:
				if light.shadow_enabled:
					active += 1
			shadows_ok = shadows_ok and active<=3
		check(rig.vehicles.size()==2 and shadows_ok,"dois carros compartilham orçamento de três sombras")
		var reflections_ok := true
		for visual: Node in opponent.find_children("*","VisualInstance3D",true,false):
			reflections_ok = reflections_ok and (visual.layers & (1<<9))==0
		check(reflections_ok,"segundo carro excluído das capturas estáticas")
		session.queue_free()
		await process_frame
	var local := session_for("P16.1",true)
	await frames(90)
	check(local.split_views.size()==2 and local.ai==null,"modo local com duas vistas e sem IA")
	Input.action_press("accelerate")
	await frames(30)
	check(local.car.driver.throttle>0.1 and local.opponent.driver.throttle<0.01,"W acelera somente J1")
	Input.action_release("accelerate")
	await frames(60)
	Input.action_press("p2_accelerate")
	Input.action_press("p2_left")
	await frames(30)
	check(local.opponent.driver.throttle>0.1 and local.opponent.driver.steering>0 and absf(local.car.driver.steering)<0.01,"setas controlam somente J2")
	Input.action_release("p2_accelerate")
	Input.action_release("p2_left")
	local.track.checkpoint_crossed_by.emit(local.opponent,0,true)
	check(local.second_expected==1 and local.expected_checkpoint==0,"voltas independentes no modo local")
	var before_camera: int = local.cameras.view_index
	local.opponent_cameras.set_view(2)
	check(local.cameras.view_index==before_camera,"câmeras independentes dos jogadores")
	Input.action_press("p2_camera")
	await process_frame
	await process_frame
	Input.action_release("p2_camera")
	check(local.opponent_cameras.view_index==0 and local.cameras.view_index==before_camera,"End alterna apenas a câmera de J2")
	paused = true
	var frozen_pose: Transform3D = local.opponent.transform
	await process_frame
	await process_frame
	check(local.opponent.transform.is_equal_approx(frozen_pose),"Esc pausa os dois carros")
	paused = false
	local.queue_free()
	await process_frame
	if "--endurance" in OS.get_cmdline_user_args():
		await endurance()
	print("DUEL_RESULT failures=",failures)
	quit(0 if failures==0 else 1)

func endurance() -> void:
	var session := session_for("P16.1",false)
	var driver := PrototypeAI.new()
	driver.car = session.car
	driver.other = session.opponent
	driver.track = session.track
	session.add_child(driver)
	var elapsed := 0.0
	while elapsed<300 and (driver.completed_circuits<3 or session.ai.completed_circuits<3):
		await frames(120)
		elapsed += 1
		if not session.car.position.is_finite() or not session.opponent.position.is_finite():
			break
	check(driver.completed_circuits>=3 and session.ai.completed_circuits>=3,"três circuitos físicos com os dois carros")
	var report := {"seconds":elapsed,"player_circuits":driver.completed_circuits,"opponent_circuits":session.ai.completed_circuits,"player_recoveries":driver.recovery_count,"opponent_recoveries":session.ai.recovery_count,"failures":failures}
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/prototype_review"))
	var file := FileAccess.open("res://build/prototype_review/endurance.json",FileAccess.WRITE)
	file.store_string(JSON.stringify(report,"  "))
	print("ENDURANCE ",JSON.stringify(report))
	session.queue_free()
	await process_frame
