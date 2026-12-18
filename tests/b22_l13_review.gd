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
	root.get_texture().get_image().save_png("res://build/b22_l13/"+name+".png")
func run():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/b22_l13"))
	root.size=Vector2i(1440,900)
	var studio=load("res://scenes/b22_l13_studio.tscn").instantiate()
	root.add_child(studio)
	await frames(3)
	for l13: bool in [false,true]:
		studio.c19=l13
		studio.rebuild()
		await frames(10)
		var model=studio.model
		var name: String=model.identity.prototype_name
		check(model.has_node("HumanCockpit/ClosedCockpitFloor") and model.has_node("FrontWing") and model.has_node("RearWing"),name+" estrutura e cockpit preservados")
		var wheels:=0
		for child in model.get_children():
			if child.name.begins_with("FrontWheel") or child.name.begins_with("RearWheel"):
				wheels+=1
				check(child.has_node("DetailedRainRubber"),name+" mantém pneu preto separado do aro")
		check(wheels==4,name+" quatro rodas especiais")
		var original: PackedVector3Array=model.rear_flag.points.duplicate()
		await frames(100)
		var moved:=0.0
		var finite:=true
		for i in range(original.size()):
			moved=maxf(moved,original[i].distance_to(model.rear_flag.points[i]))
			finite=finite and model.rear_flag.points[i].is_finite()
		check(moved>.001 and finite,name+" tecido flexível com movimento estável")
		if not l13:
			check(model.rear_flag.get_node("FlagArtwork/FlagText").text=="bolsonaro22","texto da bandeira B22")
			check(model.has_node("BlackExhaustLeft") and model.has_node("BlackExhaustRight"),"B22 dois canos pretos")
			check(model.exhaust.smoke.size()==2 and model.exhaust.sparks.size()==2,"B22 emissores separados por escapamento")
		else:
			check(model.rear_flag.star_flag and not is_instance_valid(model.exhaust),"L13 bandeira própria e sem efeitos do B22")
		for view in [0,1,3]:
			studio.set_view(view)
			await frames(30)
			await capture(name+"_view"+str(view))
		if not l13:
			model.exhaust.idle_preview=true
			await frames(30)
			model.exhaust.trigger_burst()
			await frames(5)
			check(model.exhaust.sparks[0].emitting,"B22 pulso de faíscas")
			await capture("B22_exhaust")
			model.exhaust.reset_effects()
			check(not model.exhaust.smoke[0].emitting and not model.exhaust.sparks[0].emitting,"B22 recuperação limpa efeitos")
		studio.camera.projection=Camera3D.PROJECTION_PERSPECTIVE
		studio.camera.fov=36
		studio.camera.position=Vector3(.55,1.5,-.20)
		studio.camera.look_at(Vector3(0,.83,.24))
		await frames(20)
		await capture(name+"_helmet")
	print("B22_L13_REVIEW failures=",failures)
	quit(1 if failures else 0)
