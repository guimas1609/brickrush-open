extends SceneTree

var output := ArrayMesh.new()

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var tree: Node3D = load("res://tools/tree_source/tree_small_02_1k.gltf").instantiate()
	root.add_child(tree)
	_scan(tree)
	var level := "near" if "--near" in OS.get_cmdline_user_args() else ("low" if "--low" in OS.get_cmdline_user_args() else "medium")
	ResourceSaver.save(output,"res://assets/models/tree_"+level+".res",ResourceSaver.FLAG_COMPRESS)
	print("Saved reduced 3D tree: ",output.get_surface_count()," surfaces")
	tree.queue_free()
	quit()

func _scan(node: Node) -> void:
	if node is MeshInstance3D:
		for surface_index: int in range(node.mesh.get_surface_count()):
			var arrays: Array = node.mesh.surface_get_arrays(surface_index)
			var source: Dictionary = RenderingServer.mesh_get_surface(node.mesh.get_rid(),surface_index)
			var lods: Array = source.get("lods",[])
			var leaf_level := 1 if "--near" in OS.get_cmdline_user_args() else (3 if "--low" in OS.get_cmdline_user_args() else 2)
			var bytes: PackedByteArray = lods[leaf_level if int(source.vertex_count)>100000 else mini(5,lods.size()-1)].index_data
			var indices := PackedInt32Array()
			if int(source.vertex_count)>65536:
				indices = bytes.to_int32_array()
			else:
				for i: int in range(bytes.size()/2):
					indices.append(bytes.decode_u16(i*2))
			var tool := SurfaceTool.new()
			tool.begin(Mesh.PRIMITIVE_TRIANGLES)
			for index: int in indices:
				tool.set_normal((node.global_basis * arrays[Mesh.ARRAY_NORMAL][index]).normalized())
				tool.set_uv(arrays[Mesh.ARRAY_TEX_UV][index])
				tool.add_vertex(node.global_transform * arrays[Mesh.ARRAY_VERTEX][index])
			tool.index()
			tool.generate_tangents()
			tool.commit(output)
			var material := node.mesh.surface_get_material(surface_index).duplicate() as StandardMaterial3D
			for property: String in ["albedo_texture","normal_texture","roughness_texture","metallic_texture","ao_texture"]:
				var texture: Texture2D = material.get(property)
				if texture:
					material.set(property,load("res://assets/textures/tree/"+texture.resource_path.get_file()))
			material.roughness = 0.95
			output.surface_set_material(output.get_surface_count()-1,material)
			print("Reduced surface triangles: ",indices.size()/3)
	for child: Node in node.get_children():
		_scan(child)
