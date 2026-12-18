extends SceneTree

func _initialize() -> void:
	for level: String in ["near", "medium", "forest", "low"]:
		var mesh: ArrayMesh = load("res://assets/models/tree_" + level + ".res")
		var triangles := 0
		for i: int in range(mesh.get_surface_count()):
			var arrays := mesh.surface_get_arrays(i)
			triangles += arrays[Mesh.ARRAY_INDEX].size() / 3
		print(level, " bounds=", mesh.get_aabb(), " triangles=", triangles)
	quit()
