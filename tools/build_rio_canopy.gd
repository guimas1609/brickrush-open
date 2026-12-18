extends SceneTree
func _initialize():
	var source: ArrayMesh=load("res://assets/models/tree_forest.res")
	var output:=ArrayMesh.new()
	var count:=0
	for surface in range(source.get_surface_count()):
		var arrays:=source.surface_get_arrays(surface)
		var indices: PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
		var reduced:=PackedInt32Array()
		# Preserve whole leaf cards; collapse-free reduction for a short-range canopy.
		for start in range(0,indices.size(),18):
			for offset in range(mini(6,indices.size()-start)): reduced.append(indices[start+offset])
		arrays[Mesh.ARRAY_INDEX]=reduced
		output.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		output.surface_set_material(surface,source.surface_get_material(surface))
		count+=reduced.size()/3
	ResourceSaver.save(output,"res://assets/models/tree_canopy_lod.res",ResourceSaver.FLAG_COMPRESS)
	print("Canopy LOD triangles=",count)
	quit()
