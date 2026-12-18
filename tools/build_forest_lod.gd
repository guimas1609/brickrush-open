extends SceneTree

func _initialize() -> void:
	var source: ArrayMesh = load("res://assets/models/tree_medium.res")
	var result := ArrayMesh.new()
	for surface: int in range(source.get_surface_count()):
		var arrays: Array = source.surface_get_arrays(surface)
		var material: Material = source.surface_get_material(surface)
		if "leaves" in material.resource_name:
			# Keep complete triangles with their original area. Generic aggressive
			# simplification collapses disconnected leaves into an almost bare tree.
			var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			var selected := PackedInt32Array()
			for start: int in range(0,indices.size(),12):
				for offset: int in range(mini(6,indices.size()-start)):
					selected.append(indices[start+offset])
			arrays[Mesh.ARRAY_INDEX] = selected
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		result.surface_set_material(surface,material)
	ResourceSaver.save(result,"res://assets/models/tree_forest.res",ResourceSaver.FLAG_COMPRESS)
	print("Forest LOD saved with preserved leaf area")
	quit()
