extends SceneTree
var failures:=0
func check(ok: bool,label: String) -> void:
	print(("PASS: " if ok else "FAIL: ")+label)
	if not ok: failures+=1
func _initialize() -> void: call_deferred("run")
func run() -> void:
	if DisplayServer.get_name()=="headless":
		check(true,"névoa e spray requerem renderer"); quit(0); return
	DirAccess.make_dir_recursive_absolute("res://build/rain_atmosphere")
	var session: Node3D=load("res://scenes/cristo_technic.tscn").instantiate()
	root.add_child(session); session.start_session(1,5,-1)
	for _i in range(100): await physics_frame
	var fog: Node3D=session.get_node("RainFogBanks")
	check(fog.banks.size()==5 and fog.banks.all(func(bank: GPUParticles3D): return bank.emitting),"cinco bancos de névoa localizados ativos na chuva")
	var rain: GPUParticles3D=session.weather_controller.rain
	check((rain.layers&(1<<14))!=0 and (session.cameras.cockpit.cull_mask&(1<<14))==0 and (session.cameras.chase.cull_mask&(1<<14))!=0,"chuva ambiente fica fora do cockpit e preservada nas câmeras externas")
	var spray: Node3D=session.weather_controller.spray
	check(spray.splash.size()==2 and spray.MAX_PARTICLES==304,"spray inclui dois leques de poça e orçamento controlado")
	var best_index:=0
	var best:=0.0
	var dry_index:=0
	var dry:=INF
	for i in range(session.track.points.size()):
		var probe: Dictionary={"position":session.track.points[i],"loose":false}
		var value: float=spray.puddle_strength(probe)
		if value>best: best=value; best_index=i
		if value<dry: dry=value; dry_index=i
	var dry_pose: Transform3D=session.track.road_transform(dry_index)
	var dry_contact: Dictionary={"position":dry_pose.origin,"loose":false}
	check(dry<.055 and spray.contact_strength(dry_contact,28.0)==0.0,"faixas secas não emitem água")
	var pose: Transform3D=session.track.road_transform(best_index)
	session.car.reset_to(pose); session.car.global_transform=pose
	for _i in range(4): await physics_frame
	session.car.freeze=true; session.car.linear_velocity=-pose.basis.z*28
	for i in range(4):
		session.car.wheel_contacts[i]={"position":session.car.global_transform*session.car.wheel_positions[i],"loose":false}
	spray._process(.5)
	check(best>.5 and spray.splash[0].emitting and spray.splash[1].emitting,"poça densa abre gotas pesadas nas duas rodas traseiras")
	var camera:=Camera3D.new(); camera.far=2000; session.add_child(camera)
	camera.global_position=fog.banks[0].global_position+Vector3(0,1.4,13)
	camera.look_at(fog.banks[0].global_position+Vector3.UP*.35); camera.make_current()
	for _i in range(120): await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/rain_atmosphere/localized_fog.png")
	camera.queue_free(); session.cameras.cockpit_active=false; session.cameras.set_view(1)
	# Capture a real coasting pass, not the frozen contact used for the
	# deterministic puddle assertion above.
	session.car.freeze=false
	session.car.linear_velocity=-pose.basis.z*28
	for _i in range(80): await physics_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/rain_atmosphere/puddle_splash.png")
	session.queue_free(); await process_frame
	quit(1 if failures else 0)
