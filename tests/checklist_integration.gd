extends SceneTree

var failures := 0
var session: Node3D

func _initialize() -> void: call_deferred("run")

func check(ok: bool,label: String) -> void:
	print(("PASS " if ok else "FAIL ")+label)
	if not ok: failures += 1

func frames(count: int) -> void:
	for i in count: await process_frame

func hit_obstacle(pose: Transform3D, direction: Vector3, label: String) -> void:
	var crash: Node = session.car.get_node("LegoCrash")
	session.car.reset_to(pose)
	session.car.driver.throttle = 0
	for i in 45: await physics_frame
	session.car.linear_velocity = direction*32.0
	var collided := false
	for i in 100:
		await physics_frame
		if crash.active:
			collided = true
			break
	check(collided,label+" triggers breakup through real physics")
	if collided:
		check(crash.poses.size()==80 and crash.wheel_debris.size()==4,label+" releases bricks and four wheels")
		await frames(10)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://build/checklist_review/"+label+"_collision.png")
		await frames(120)
		check(not crash.active and not session.car.freeze,label+" automatically restores control")

func run() -> void:
	DirAccess.make_dir_recursive_absolute("res://build/checklist_review")
	root.size = Vector2i(1280,720)
	session = load("res://scenes/egypt_pyramids.tscn").instantiate()
	root.add_child(session)
	session.car.driver.automated = true
	for i in 90: await physics_frame
	var palms: Array[Node] = session.track.find_children("PalmCollision_*","StaticBody3D",true,false)
	check(not palms.is_empty(),"Egypt palms have physical trunks")
	var palm: Node3D = palms[0]
	var pose := Transform3D(Basis.IDENTITY,palm.global_position+Vector3(0,.82,8))
	await hit_obstacle(pose,Vector3.FORWARD,"palm")
	var stand: Node3D = session.find_child("DesertGrandstand_0",true,false)
	pose = Transform3D(Basis.looking_at(stand.global_basis.z,Vector3.UP),stand.to_global(Vector3(0,.82,-9)))
	await hit_obstacle(pose,stand.global_basis.z,"crowd")
	session.free()
	await process_frame
	for climate in [0,1,2]:
		session = load("res://scenes/cristo_technic.tscn").instantiate()
		root.add_child(session)
		session.start_session(climate,root.get_node("GameSelection").index_for("p164"),-1)
		session.car.driver.automated = true
		await frames(15)
		var crowd: Node = session.get_node("RioCrowd")
		check(crowd.stands.size()==4,"Rio climate %d has four crowd terraces" % climate)
		var total := 0
		for module: Node3D in crowd.stands:
			total += module.spectator_count
			check(module.spectator_count>=50,"Each terrace has a populated audience")
			check(module.has_node("CrowdStructureCollision"),"Rio stand has collision")
		check(total>=250,"Rio climate %d has populated grandstands: %d" % [climate,total])
		check(session.car.has_node("LegoCrash"),"P16.4 also supports breakup in Rio")
		var fx: Node = session.get_node("TireSmokeEffects")
		check(fx.smoke.all(func(e: CPUParticles3D): return e.mesh.material.billboard_keep_scale and e.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF),"Smoke respects size and never casts solid shadows")
		session.car.freeze = true
		session.car.linear_velocity = Vector3(0,0,-34)
		for wheel in 4:
			session.car.wheel_contacts[wheel] = {"position":session.car.global_position,"loose":false,"skid":.72}
		fx._process(.016)
		check(fx.smoke.all(func(e: CPUParticles3D): return not e.emitting),"Ordinary dry driving has no tire smoke")
		check(fx.water.all(func(e: CPUParticles3D): return e.emitting == (climate==1)),"Water spray only runs in rain, never on dry night asphalt")
		for wheel in 4: session.car.wheel_contacts[wheel]["skid"] = .995
		fx._process(.016)
		check(fx.smoke[2].emitting == (climate!=1) and not fx.smoke[0].emitting,"Only extreme dry drift has a small rear tire trace")
		session.free()
		await process_frame
	print("CHECKLIST_FAILURES=",failures)
	quit(1 if failures else 0)
