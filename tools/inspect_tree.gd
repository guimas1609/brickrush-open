extends SceneTree

func _initialize() -> void:
	var tree: Node3D = load("res://tools/tree_source/tree_small_02_1k.gltf").instantiate()
	_scan(tree)
	tree.free()
	quit()

func _scan(node: Node) -> void:
	if node is MeshInstance3D:
		for i: int in range(node.mesh.get_surface_count()):
			var surface: Dictionary = RenderingServer.mesh_get_surface(node.mesh.get_rid(),i)
			print(node.name," vertices=",surface.get("vertex_count")," indices=",surface.get("index_count"))
			for lod: Dictionary in surface.get("lods",[]):
				print("LOD ",lod.keys()," threshold=",lod.get("edge_length")," bytes=",lod.get("index_data",PackedByteArray()).size())
	for child: Node in node.get_children():
		_scan(child)
