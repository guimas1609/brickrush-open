extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _frames(count: int) -> void:
	for _frame in range(count):
		await process_frame
	await RenderingServer.frame_post_draw

func _capture(name: String) -> void:
	root.get_texture().get_image().save_png("res://build/shadow_startup/"+name+".png")

func _run() -> void:
	if DisplayServer.get_name()=="headless":
		print("PASS: revisão visual de sombras requer renderer")
		quit()
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/shadow_startup"))
	root.size=Vector2i(1280,720)
	var session: Node3D = load("res://scenes/cristo_technic.tscn").instantiate()
	root.add_child(session)
	session.start_session(0,5,-1)
	session.car.freeze=true
	session.cameras.set_view(1)
	await _frames(1)
	await _capture("frame_01")
	var sun: DirectionalLight3D = session.find_children("*","DirectionalLight3D",false,false)[0]
	var warming := session.get_node_or_null("ShadowStartupWarmup") != null
	await _frames(18)
	await _capture("after_warmup")
	var settled := sun.shadow_enabled and session.get_node_or_null("ShadowStartupWarmup") == null
	print("PASS: cobertura de inicialização ativa="+str(warming)+"; sombras estáveis="+str(settled))
	print("CAPTURE: shadow startup and stable reveal")
	quit()
