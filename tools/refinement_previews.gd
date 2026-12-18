extends SceneTree

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var viewport := SubViewport.new()
	viewport.size=Vector2i(640,360)
	viewport.own_world_3d=true
	viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	viewport.msaa_3d=Viewport.MSAA_4X
	root.add_child(viewport)
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode=Environment.BG_COLOR
	environment.background_color=Color("152433")
	environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color=Color("b4cfdf")
	environment.ambient_light_energy=.7
	environment.tonemap_mode=Environment.TONE_MAPPER_ACES
	world.environment=environment; viewport.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-45,-35,0); sun.light_energy=1.6
	viewport.add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees=Vector3(-30,145,0); fill.light_energy=.6
	viewport.add_child(fill)
	var camera := Camera3D.new()
	camera.position=Vector3(4.5,3.3,-6.6); camera.fov=43
	viewport.add_child(camera); camera.look_at(Vector3(0,.5,0)); camera.make_current()
	for car_id: String in ["p16lego","c19lego","p163lego"]:
		var identity: PrototypeIdentity=load("res://resources/"+car_id+"_identity.tres")
		var model: Node3D=identity.model_script.new(); model.identity=identity
		viewport.add_child(model)
		for i in 20: await process_frame
		await RenderingServer.frame_post_draw
		assert(viewport.get_texture().get_image().save_png("res://assets/ui/previews/cars/"+car_id+".png")==OK)
		print("PREVIEW ",car_id)
		model.free()
	viewport.free()
	quit()
