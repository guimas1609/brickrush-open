extends SceneTree
var failures:=0
func _initialize(): call_deferred("run")
func check(ok: bool,label: String):
	print(("PASS " if ok else "FAIL ")+label)
	if not ok: failures+=1
func frames(n: int):
	for i in range(n): await process_frame
func capture(path: String):
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/p16lego/crash/"+path+".png")
func run():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/p16lego/crash"))
	root.size=Vector2i(1440,900)
	var session=load("res://scenes/cristo_technic.tscn").instantiate()
	root.add_child(session); session.start_session(0,root.get_node("GameSelection").index_for("p16lego"))
	session.car.driver.automated=true
	for i in range(120): await physics_frame
	session.cameras.set_view(0); session.motion_effects[0].preset=2
	await frames(40); await capture("mirrors")
	var crash=session.car.get_node("LegoCrash")
	check(session.assembly.model.get_node("FunctionalMirrors").glasses[0].mesh.size.is_equal_approx(Vector2(.1575,.0735)),"retrovisores reduzidos 30% com reflexão funcional")
	session.car.impact.emit(.2)
	check(not crash.active,"toques leves não desmontam o carro")
	var recovered: int=session.recovery_count
	session.car.impact.emit(.8)
	check(crash.active and session.cameras.view_index==1 and crash.poses.size()==80 and crash.wheel_debris.size()==4,"impacto forte aciona blocos, quatro pneus e câmera externa")
	paused=true
	var before: float=crash.elapsed
	await frames(5)
	check(crash.elapsed==before,"pausa congela a animação")
	paused=false
	await frames(25); await capture("breakup")
	await frames(150)
	check(not crash.active and session.recovery_count==recovered+1,"animação termina com recuperação automática no trecho seguro")
	check(session.cameras.view_index==0 and not session.car.freeze and not session.lap_running,"câmera anterior e controle restaurados; volta invalidada")
	await frames(30); await capture("restored")
	session.car.impact.emit(.8); session.recovery_cooldown=0; session._reset()
	check(not crash.active and not session.car.freeze,"R/Y pode interromper a animação sem travar o carro")
	await frames(3)
	check(session.find_children("LegoCrashDebris","Node3D",true,false).is_empty() and crash.wheel_debris.is_empty(),"blocos e pneus removidos depois da recuperação")
	# Drive sideways into the actual guard rail to verify the physics signal path.
	var pose: Transform3D=session.track.road_transform(0)
	pose.origin+=session.track.road_sides[0]*6.5
	session.car.reset_to(pose)
	for i in range(4): await physics_frame
	session.car.linear_velocity=session.track.road_sides[0]*32
	var collided:=false
	for i in range(90):
		await physics_frame
		if crash.active:
			collided=true
			break
	check(collided,"colisão física real no guarda-corpo aciona a quebra")
	if collided:
		await frames(20); await capture("real_collision")
		await frames(140)
	print("LEGO_CRASH failures=",failures)
	quit(1 if failures else 0)

