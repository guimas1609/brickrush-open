extends SceneTree
var failures:=0
func _initialize(): call_deferred("run")
func check(ok: bool,label: String):
	print(("PASS " if ok else "FAIL ")+label)
	if not ok: failures+=1
func frames(n: int):
	for i in range(n): await process_frame
func capture(name: String):
	if DisplayServer.get_name()=="headless": return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/rio_immersion/after/"+name+".png")
func run():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/rio_immersion/after"))
	root.size=Vector2i(1440,900)
	var session=load("res://scenes/cristo_technic.tscn").instantiate()
	root.add_child(session)
	session.mode_picker.select(1)
	session.second_picker.show()
	await frames(3)
	await capture("menu")
	check(session.motion_picker.selected==0 and session.motion_picker.item_count==3,"Intenso padrão e três opções de movimento")
	session.start_session(1 if "--rain" in OS.get_cmdline_user_args() else 0,0,1)
	for i in range(150): await physics_frame
	var duo=session.duo
	session.car.freeze=true
	duo.car.freeze=true
	check(session.motion_effects.size()==2,"um efeito por jogador")
	session.car.linear_velocity=Vector3(0,0,-40)
	duo.car.linear_velocity=Vector3.ZERO
	await frames(90)
	check(session.motion_effects[0].strength>.97 and session.motion_effects[1].strength<.01,"velocidades diferentes geram intensidades independentes")
	check(session.cameras.arcade_chase_fov_delta<=8.01 and session.cameras.arcade_cockpit_fov_delta<=4.01,"abertura limitada a 8 e 4 graus")
	await capture("speed_duo_"+("rain" if session.weather_index else "sun"))
	for view in [0,1,2]:
		session.cameras.set_view(view)
		duo.cameras.set_view(view)
		await frames(45)
		await capture("camera_%d_%s" % [view,"rain" if session.weather_index else "sun"])
	paused=true
	await frames(3)
	check(session.motion_effects[0].strength==0 and session.motion_effects[1].strength==0,"pausa limpa efeitos dos dois jogadores")
	paused=false
	await frames(30)
	session.car.reset_to(session.track.spawn_transform())
	check(session.motion_effects[0].strength==0,"recuperação limpa movimento acumulado")
	session.motion_effects[0].preset=2
	await frames(5)
	check(session.motion_effects[0].strength==0,"Desligado elimina efeito")
	session.motion_effects[0].preset=1
	session.car.linear_velocity=Vector3(0,0,-40)
	await frames(80)
	check(session.motion_effects[0].strength>.35 and session.motion_effects[0].strength<.39,"Suave reduz intensidade sem alterar velocidade")
	var halo=session.assembly.model.exterior.get_node("RaisedHalo")
	var highest:=0.0
	for node: MeshInstance3D in halo.get_children():
		for point: Vector3 in node.mesh.get_faces(): highest=maxf(highest,(node.transform*point).y)
	check(highest>1.17 and highest<1.22,"halo elevado sem mudar olhos do piloto")
	var scenery=session.track.art.scenery
	check(scenery.height_samples.size()==(scenery.GRID_SIZE+1)*(scenery.GRID_SIZE+1),"vegetação usa malha real do terreno")
	var invalid:=0
	for group: MultiMeshInstance3D in session.track.find_children("NaturalTreeBranches*","MultiMeshInstance3D",true,false):
		for i in range(group.multimesh.instance_count):
			var at: Vector3=group.to_global(group.multimesh.get_instance_transform(i).origin)
			var ground_delta: float=at.y-scenery.rendered_height(at.x,at.z)
			if ground_delta>.03 or ground_delta<-.25: invalid+=1
	check(invalid==0,"troncos ancorados na superfície renderizada")
	# Independent scenic camera, unaffected by the per-player overlays.
	var camera:=Camera3D.new()
	camera.far=2500
	camera.fov=58
	camera.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
	session.add_child(camera)
	# Render scenic inspection in the upper viewport, retaining the second view.
	camera.reparent(duo.split_views[0],false)
	camera.make_current()
	session.motion_effects[0].preset=2
	for shot in ["monument","bay","approach","head"]:
		if shot=="monument":
			camera.position=Vector3(52,133,69)
			camera.look_at(Vector3(0,110,0))
		elif shot=="bay":
			camera.position=Vector3(-90,150,290)
			camera.look_at(Vector3(150,25,480))
		elif shot=="approach":
			camera.position=Vector3(8,103,-155)
			camera.look_at(Vector3(0,114,0))
		else:
			camera.position=Vector3(9,124,24)
			camera.look_at(Vector3(0,122,0))
		await frames(60)
		await capture(shot+"_"+("rain" if session.weather_index else "sun"))
	print("RIO_IMMERSION failures=",failures)
	session.queue_free()
	await process_frame
	quit(1 if failures else 0)

