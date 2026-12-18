extends SceneTree
func _initialize() -> void:
	for level: String in ["medium","low"]:
		var mesh: Mesh = load("res://assets/models/tree_"+level+".res")
		for i: int in range(mesh.get_surface_count()):
			var material := mesh.surface_get_material(i) as StandardMaterial3D
			print(level," surface=",i," verts=",mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX].size()," material=",material.resource_name," color=",material.albedo_color," texture=",material.albedo_texture.resource_path)
	var source: Node3D = load("res://tools/tree_source/tree_small_02_1k.gltf").instantiate()
	_scan(source)
	source.free()
	quit()
func _scan(node: Node) -> void:
	if node is MeshInstance3D:
		for i: int in range(node.mesh.get_surface_count()):
			var data: Dictionary = RenderingServer.mesh_get_surface(node.mesh.get_rid(),i)
			var counts: Array = []
			for lod: Dictionary in data.get("lods",[]):
				counts.append(lod.index_data.size())
			print("SOURCE ",node.name," verts=",data.vertex_count," lodbytes=",counts)
	for child: Node in node.get_children():
		_scan(child)
