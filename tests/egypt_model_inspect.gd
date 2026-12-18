extends SceneTree

const MODELS: Array[PackedScene] = [
	preload("res://palmeira_palha_lp.glb"),
	preload("res://piramide-3.glb"),
	preload("res://sand_dune.glb")
]

func _initialize() -> void:
	call_deferred("inspect")

func inspect() -> void:
	for packed in MODELS:
		var model:=packed.instantiate() as Node3D
		root.add_child(model)
		await process_frame
		var mesh_count:=0
		for child in model.find_children("*","MeshInstance3D",true,false):
			var mesh:=child as MeshInstance3D
			print("EGYPT_MESH ",model.name," ",mesh.name," local=",mesh.get_aabb()," at=",mesh.global_position," scale=",mesh.global_basis.get_scale())
			mesh_count+=1
		print("EGYPT_MODEL ",model.name," meshes=",mesh_count)
		model.queue_free()
	quit()
