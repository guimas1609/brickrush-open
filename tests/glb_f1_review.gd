extends SceneTree

func _initialize() -> void: call_deferred("run")
func frames(n: int) -> void:
	for i in n: await process_frame
func bounds_of(node: Node3D) -> AABB:
	var bounds := AABB()
	var initialized := false
	for mesh: MeshInstance3D in node.find_children("*","MeshInstance3D",true,false):
		if mesh.mesh==null: continue
		var box: AABB=mesh.global_transform*mesh.get_aabb()
		bounds=bounds.merge(box) if initialized else box
		initialized=true
	return bounds
func run() -> void:
	DirAccess.make_dir_recursive_absolute("res://build/glb_f1_review")
	root.size=Vector2i(1440,900)
	root.msaa_3d=Viewport.MSAA_DISABLED
	var stage := Node3D.new(); root.add_child(stage)
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode=Environment.BG_COLOR
	environment.background_color=Color("172632")
	environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color=Color("d2dce6"); environment.ambient_light_energy=.35
	environment.tonemap_mode=Environment.TONE_MAPPER_ACES
	environment.tonemap_exposure=.70
	environment.ssao_enabled=false
	world.environment=environment; stage.add_child(world)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees=Vector3(-48,-28,0)
	sun.light_energy=1.1; sun.light_color=Color("fff0d8"); sun.shadow_enabled=true
	sun.directional_shadow_max_distance=25; sun.shadow_bias=.015; sun.shadow_normal_bias=.08
	stage.add_child(sun)
	var fill := DirectionalLight3D.new(); fill.rotation_degrees=Vector3(-30,145,0)
	fill.light_energy=.35; fill.light_color=Color("b7d4ed"); stage.add_child(fill)
	RacingGeometry.box(stage,Vector3(200,.10,200),Vector3(0,-.055,0),Color("58616a"))
	var document := GLTFDocument.new(); var state := GLTFState.new()
	var error := document.append_from_file("res://lego_f1_apxgp.glb",state)
	assert(error==OK,"GLB must parse successfully.")
	var model := document.generate_scene(state)
	assert(model!=null,"GLB must generate a scene.")
	var holder := Node3D.new(); stage.add_child(holder); holder.add_child(model)
	var raw := bounds_of(model)
	print("GLB_F1_RAW_BOUNDS ",raw)
	assert(raw.size.length()>0,"GLB must have visible geometry.")
	model.position-=Vector3(raw.get_center().x,raw.position.y,raw.get_center().z)
	holder.scale=Vector3.ONE*(4.8/maxf(raw.size.x,raw.size.z))
	if raw.size.x>raw.size.z: holder.rotation.y=PI*.5
	print("GLB_F1_NORMALIZED bounds=",bounds_of(model)," mesh_nodes=",model.find_children("*","MeshInstance3D",true,false).size())
	var camera := Camera3D.new(); camera.fov=43; camera.far=300
	stage.add_child(camera); camera.make_current()
	for view: String in ["three_quarter_a","three_quarter_b","detail"]:
		camera.position=Vector3(4.4,2.7,-5.8) if view=="three_quarter_a" else Vector3(-4.3,2.5,5.4)
		var target := Vector3(0,.55,0)
		if view=="detail":
			camera.position=Vector3(1.6,1.7,-.8); target=Vector3(0,.60,.05)
		camera.look_at(target)
		await frames(40); await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png("res://build/glb_f1_review/"+view+".png")==OK)
		print("GLB_F1_CAPTURE ",view)
	print("GLB_F1_VISUAL_OK")
	quit()
