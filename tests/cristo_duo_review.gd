extends SceneTree
var failures:=0
func _initialize(): call_deferred("run")
func check(ok: bool,label: String):
	print(("PASS " if ok else "FAIL ")+label)
	if not ok: failures+=1
func frames(n: int):
	for i in range(n): await process_frame
func physics(n: int):
	for i in range(n): await physics_frame
func capture(name: String):
	if DisplayServer.get_name()=="headless": return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/b22_l13/"+name+".png")
func run():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/b22_l13"))
	root.size=Vector2i(1440,900)
	var session=load("res://scenes/cristo_technic.tscn").instantiate()
	root.add_child(session)
	session.start_session(0,2,3)
	await physics(150)
	var duo=session.duo
	check(duo.split_views.size()==2,"duas telas no mesmo mundo do Rio")
	check(duo.split_views[0].world_3d==duo.split_views[1].world_3d,"cenário compartilhado entre as duas câmeras")
	check(session.assembly.identity.prototype_name=="B22" and duo.assembly.identity.prototype_name=="L13","B22 em cima e L13 embaixo")
	check(session.car.grounded_wheels>=3 and duo.car.grounded_wheels>=3,"dois carros apoiados no piso")
	check(session.car.position.distance_to(duo.car.position)>4,"largada sem sobreposição")
	check(duo.car.driver.action_prefix=="p2_","comandos exclusivos do jogador 2")
	var p1: Vector3=session.car.position
	var p2: Vector3=duo.car.position
	Input.action_press("p2_accelerate")
	await physics(100)
	Input.action_release("p2_accelerate")
	check(duo.car.position.distance_to(p2)>1 and session.car.position.distance_to(p1)<.5,"setas movem apenas J2")
	var first_view: int=session.cameras.view_index
	var second_view: int=duo.cameras.view_index
	Input.action_press("p2_camera")
	await frames(2)
	Input.action_release("p2_camera")
	check(duo.cameras.view_index!=second_view and session.cameras.view_index==first_view,"End troca só a câmera do J2")
	duo.cameras.set_view(1)
	duo._checkpoint(duo.car,0,true)
	check(duo.running and duo.expected==1 and session.expected_checkpoint==0,"voltas independentes por jogador")
	var count: int=duo.recovery_count
	Input.action_press("p2_reset")
	await frames(2)
	Input.action_release("p2_reset")
	await physics(100)
	check(duo.recovery_count==count+1 and not duo.running,"Home recupera somente J2 e invalida sua volta")
	var fx=session.assembly.model.exhaust
	check(fx.car==session.car and duo.assembly.model.rear_flag.car==duo.car,"acessórios ligados ao jogador correto")
	session.car.driver.automated=true
	session.car.driver.throttle=.7
	await physics(80)
	check(fx.pulse_count>0,"aceleração real aciona escapamentos do B22")
	session.car.driver.throttle=0
	session.car.gear=4
	session.car.shift_cooldown=0
	count=fx.pulse_count
	session.car._update_engine(10,0,.01)
	check(session.car.gear==3 and fx.pulse_count==count+1,"redução real aciona faíscas do B22")
	session._reset()
	await physics(150)
	check(fx.burst==0,"recuperação interrompe pulso de faíscas")
	paused=true
	var before: PackedVector3Array=duo.assembly.model.rear_flag.points.duplicate()
	count=duo.recovery_count
	Input.action_press("p2_reset")
	await frames(4)
	Input.action_release("p2_reset")
	check(duo.recovery_count==count and duo.assembly.model.rear_flag.points==before,"pausa bloqueia recuperação e congela bandeira")
	paused=false
	await frames(4)
	# Frame both cars together near the monument, with a separate camera per player.
	var index: int=session.track.spiral_entry+30
	var pose: Transform3D=session.track.road_transform(index)
	session.car.reset_to(duo.safe_transform(index,-1))
	duo.car.reset_to(duo.safe_transform(index,1))
	await physics(90)
	session.car.freeze=true
	duo.car.freeze=true
	session.cameras.set_view(1)
	duo.cameras.set_view(1)
	await frames(80)
	await capture("rio_duo_chase")
	session.cameras.set_view(0)
	duo.cameras.set_view(0)
	await frames(45)
	await capture("rio_duo_cockpit")
	session.cameras.set_view(1)
	duo.cameras.set_view(1)
	print("CRISTO_DUO failures=",failures)
	quit(1 if failures else 0)
