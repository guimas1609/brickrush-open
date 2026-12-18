extends SceneTree

func _initialize() -> void:
	var model:=preload("res://the_great_sphinx_of_giza_-_egypt.glb").instantiate() as Node3D
	root.add_child(model)
	for item in model.find_children("*","MeshInstance3D",true,false):
		var mesh:=item as MeshInstance3D
		print("SPHINX_MESH ",mesh.name," aabb=",mesh.get_aabb()," global=",mesh.global_transform)
	quit()
