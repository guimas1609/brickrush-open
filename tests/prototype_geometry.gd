extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var model: Node3D = load("res://scripts/p161_model.gd").new()
	root.add_child(model)
	var checked := 0
	var inward := 0
	for node: Node in model.find_children("*","MeshInstance3D",true,false):
		if node.has_meta("molded_panel"):
			var arrays: Array = node.mesh.surface_get_arrays(0)
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
			for i: int in range(vertices.size()):
				checked += 1
				if not normals[i].is_finite() or absf(normals[i].length()-1)>0.01:
					inward += 1
			for i: int in range(vertices.size()-36,vertices.size()):
				var expected := -1.0 if i<vertices.size()-18 else 1.0
				if normals[i].z*expected<0.99:
					inward += 1
	print("GEOMETRY checked=",checked," inward=",inward)
	model.queue_free()
	await process_frame
	quit(0 if inward==0 else 1)
