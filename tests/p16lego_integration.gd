extends SceneTree
var failures:=0
func _initialize(): call_deferred("run")
func check(ok: bool,label: String):
	print(("PASS " if ok else "FAIL ")+label)
	if not ok: failures+=1
func frames(n: int):
	for i in range(n): await process_frame
func body_bounds(model: Node3D) -> AABB:
	var result:=AABB()
	var initialized:=false
	for node: MeshInstance3D in model.exterior.find_children("*","MeshInstance3D",true,false):
		var bounds: AABB=(model.global_transform.affine_inverse()*node.global_transform)*node.get_aabb()
		result=bounds if not initialized else result.merge(bounds)
		initialized=true
	return result
func run():
	root.size=Vector2i(1440,900)
	var session=load("res://scenes/cristo_technic.tscn").instantiate()
	root.add_child(session)
	check(session.roster.size()>=5 and session.car_picker.item_count==session.roster.size() and session.second_picker.item_count==session.roster.size(),"P16LEGO disponível para os dois jogadores junto aos quatro carros existentes")
	check(session.roster[0].prototype_name=="P16.4" and session.roster[2].prototype_name=="B22" and session.roster[3].prototype_name=="L13","P16 original, B22 e L13 mantidos nas posições existentes")
	session.start_session(1,0,4)
	session.car.driver.automated=true; session.duo.car.driver.automated=true
	for i in range(120): await physics_frame
	var old=session.car
	var car=session.duo.car
	var assembly=session.duo.assembly
	var model=assembly.model
	old.freeze=true; car.freeze=true
	check(car.config==old.config and car.mass==old.mass and car.wheel_positions==old.wheel_positions,"P16LEGO usa a mesma física, massa, bitola e entre-eixos do P16")
	var old_shape: BoxShape3D=old.find_children("*","CollisionShape3D",false,false)[0].shape
	var new_shape: BoxShape3D=car.find_children("*","CollisionShape3D",false,false)[0].shape
	check(old_shape.size==new_shape.size and car.geometry_length_scale==1.12,"colisão e escala longitudinal originais preservadas")
	check(model.scale==session.assembly.model.scale and assembly.car.config.wheel_radius==old.config.wheel_radius,"escala de montagem e raio físico dos pneus preservados")
	var before:=body_bounds(session.assembly.model)
	var after:=body_bounds(model)
	check(before.position.distance_to(after.position)<.01 and before.end.distance_to(after.end)<.01,"envelope externo do P16 mantido com tolerância de 1 cm para as peças")
	check(model.lego_piece_count>500 and model.lego_stud_count>300,"carroceria construída com centenas de blocos e pinos")
	var g=preload("res://scripts/lego_geometry.gd").new()
	g.brick(Vector3.ZERO,Vector3.ONE,Color.RED)
	g.stud(Vector3(0,.55,0),.1,.1,Color.RED)
	var merged: MeshInstance3D=g.finish(model,"MergeRegression",model)[0]
	var arrays: Array=merged.mesh.surface_get_arrays(0)
	var bottom_referenced:=false
	for index: int in arrays[Mesh.ARRAY_INDEX]:
		if arrays[Mesh.ARRAY_VERTEX][index].y<-.4: bottom_referenced=true
	check(bottom_referenced,"mistura de blocos e pinos mantém as faces dos blocos no mesh combinado")
	merged.queue_free()
	car.gear=5; car.engine_rpm=12000; car.linear_velocity=Vector3(0,0,-50)
	car.driver.throttle=.7; car.driver.brake=.2; car.steer=.4
	var previous: Transform3D=model.lego_cockpit.forearms[0].transform
	assembly._process(.15)
	check(model.lego_cockpit.gear_label.text=="5" and model.lego_cockpit.speed_label.text=="180 km/h" and model.lego_cockpit.rpm_label.text=="12000 RPM","painel usa marcha, velocidade e RPM reais do carro")
	check(is_equal_approx(model.lego_cockpit.input_bars[0].scale.x,.168) and is_equal_approx(model.lego_cockpit.input_bars[1].scale.x,.048),"barras acompanham acelerador e freio reais")
	check(absf(model.wheel.rotation.z)>.1 and previous!=model.lego_cockpit.forearms[0].transform,"volante, mãos e braços articulados acompanham a direção")
	assembly.cockpit_visible=false; assembly._process(.01)
	check(model.get_node("ExternalHelmet").visible and model.hands.visible,"piloto e mãos completos na câmera externa")
	assembly.cockpit_visible=true; assembly._process(.01)
	var head_layer: int=model.get_meta("driver_head_layer")
	check(model.get_node("ExternalHelmet").visible and assembly.car==car and (session.duo.cameras.cockpit.cull_mask&head_layer)==0 and (session.cameras.cockpit.cull_mask&head_layer)!=0,"capacete oculto só da própria câmera e visível para o outro jogador")
	var eye_shell: GeometryInstance3D=model.lego_cockpit.get_node("EyeCockpitShell").get_child(0)
	check((eye_shell.layers&session.duo.cameras.cockpit.cull_mask)!=0 and (eye_shell.layers&session.cameras.cockpit.cull_mask)==0 and (eye_shell.layers&session.duo.cameras.chase.cull_mask)==0,"laterais internas finas exclusivas da própria visão; exterior preservado nas outras câmeras")
	var mirrors=model.get_node("FunctionalMirrors")
	check(mirrors.glasses.size()==2 and (DisplayServer.get_name()=="headless" or mirrors.views.size()==2),"dois retrovisores funcionais na variante LEGO")
	car.linear_velocity=Vector3.ZERO; car.driver.throttle=0; car.driver.brake=0; car.steer=0
	var count: int=session.duo.recovery_count
	Input.action_press("p2_reset"); await frames(2); Input.action_release("p2_reset")
	for i in range(20): await physics_frame
	check(session.duo.recovery_count==count+1,"recuperação do P16LEGO funciona para J2")
	session.cameras.set_view(0); session.duo.cameras.set_view(0)
	await frames(40)
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://build/p16lego/after/duo_cockpits_rain.png")
	FileAccess.open("res://build/p16lego/after/validation.json",FileAccess.WRITE).store_string(JSON.stringify({"failures":failures,"body_bricks":model.lego_piece_count,"body_studs":model.lego_stud_count,"original_body_bounds":str(before),"lego_body_bounds":str(after)},"  "))
	print("P16LEGO failures=",failures," bricks=",model.lego_piece_count," studs=",model.lego_stud_count)
	quit(1 if failures else 0)

