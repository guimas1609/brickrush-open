extends SceneTree

func _initialize() -> void:
	call_deferred("_bake")

func _bake() -> void:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(1024, 1024)
	viewport.transparent_bg = true
	viewport.own_world_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var tree: Node3D = load("res://tools/tree_source/tree_small_02_1k.gltf").instantiate()
	viewport.add_child(tree)
	var bounds := _bounds(tree)
	print("Tree bounds: ", bounds)
	var center := bounds.get_center()
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = maxf(bounds.size.x, bounds.size.y) * 1.1
	viewport.add_child(camera)
	camera.position = center + Vector3(0, 0, maxf(bounds.size.z, 10.0) * 2)
	camera.look_at(center)
	camera.make_current()
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, -35, 0)
	sun.light_energy = 0.7
	viewport.add_child(sun)
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0, 0, 0, 0)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.8, 0.84, 0.86)
	environment.ambient_light_energy = 0.7
	world.environment = environment
	viewport.add_child(world)
	for i: int in range(20):
		await process_frame
	await RenderingServer.frame_post_draw
	viewport.get_texture().get_image().save_png("res://assets/textures/tree_baked.png")
	print("Saved tree_baked.png")
	quit()

func _bounds(node: Node3D) -> AABB:
	var bounds := AABB()
	if node is MeshInstance3D:
		bounds = node.global_transform * node.get_aabb()
	for child: Node in node.get_children():
		if child is Node3D:
			bounds = bounds.merge(_bounds(child))
	return bounds
