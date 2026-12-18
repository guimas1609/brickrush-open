extends SceneTree
var failures:=0
func _initialize(): call_deferred("run")
func check(ok: bool,label: String):
	print(("PASS " if ok else "FAIL ")+label)
	if not ok: failures+=1
func frames(n: int):
	for i in range(n): await process_frame
func run():
	root.size=Vector2i(1440,900)
	var session=load("res://scenes/cristo_technic.tscn").instantiate()
	root.add_child(session)
	check(session.roster[2].prototype_name=="B22" and session.roster[3].prototype_name=="L13" and session.car_picker.item_count==session.roster.size() and session.roster[4].prototype_name=="P16LEGO","B22 e L13 preservados na seleção do menu")
	session.start_session(0,0)
	session.car.driver.automated=true
	for i in range(150): await physics_frame
	session.car.freeze=true
	var model=session.assembly.model
	check(model.has_node("FunctionalMirrors") and model.get_node("FunctionalMirrors").glasses.size()==2,"dois retrovisores no P16")
	check(model.has_method("set_surface_wetness") and model.abs_panels.size()>=20,"P16 usa painéis próprios e acabamento ABS")
	var finite:=true
	for node: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		if node.mesh:
			for point: Vector3 in node.mesh.get_faces(): finite=finite and point.is_finite()
	check(finite,"geometria do P16 sem vértices inválidos")
	check(model.identity.length_scale==1.12 and is_equal_approx(session.car.wheel_positions[2].z-session.car.wheel_positions[0].z,3.136),"proporções mecânicas aprovadas preservadas")
	session.cameras.set_view(1)
	var camera:=Camera3D.new()
	session.add_child(camera)
	camera.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
	camera.fov=48
	camera.position=session.car.to_global(Vector3(3,1.6,-4.8))
	camera.look_at(session.car.to_global(Vector3(0,.10,-.2)))
	camera.make_current()
	for climate in [0,1]:
		if climate==1:
			session.weather_index=1
			session.weather_controller.apply_environment(session,session.weather_profiles[1])
			session.weather_controller.configure_effects(session)
			for label: Node in session.hud.get_parent().find_children("*","Label",true,false):
				if label.text.begins_with("CRISTO TECHNIC"): label.text="CRISTO TECHNIC · P16.4 · CHUVA"
		await frames(90)
		var calibrated:=true
		for material: StandardMaterial3D in model.abs_panels:
			calibrated=calibrated and material.metallic==0 and not material.clearcoat_enabled and material.roughness>=.31 and material.roughness<=.52
		check(calibrated,"ABS sem brilho metálico ou verniz excessivo: "+("Sol" if climate==0 else "Chuva"))
		if DisplayServer.get_name()!="headless":
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://build/p164_technic/after/rio_"+("sun" if climate==0 else "rain")+".png")
	session.cameras.set_view(0)
	session.cameras.cockpit.make_current()
	await frames(120)
	var mirrors=model.get_node("FunctionalMirrors")
	if DisplayServer.get_name()!="headless":
		check(mirrors.views.size()==2 and mirrors.cameras[0].cull_mask&mirrors.GLASS_LAYER==0,"visão traseira real sem reflexão recursiva")
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://build/p164_technic/after/rio_mirrors.png")
	print("P164_RIO failures=",failures)
	quit(1 if failures else 0)

