extends Node
func _ready() -> void:
	call_deferred("run")
func run() -> void:
	DriverInput.configure()
	var sel=get_node("/root/GameSelection")
	sel.selected_car=sel.index_for("mototaxi"); sel.selected_mode="training"; sel.selected_map="rio"; sel.mototaxi_outfit=0
	var garage=load("res://scripts/car_customization.gd").new(); get_tree().root.add_child(garage)
	for i in 100: await get_tree().process_frame
	var model=garage.preview_assembly.model
	for node in model.find_children("*","MeshInstance3D",true,false):
		var mi=node as MeshInstance3D
		if mi.mesh==null: continue
		var bounds: AABB=mi.global_transform*mi.mesh.get_aabb()
		if bounds.position.y>1.8 or bounds.end.y>2.0 or absf(bounds.position.x)>1.4 or absf(bounds.end.x)>1.4 or absf(bounds.position.z)>1.5 or absf(bounds.end.z)>1.5:
			print("OUTLIER ",mi.get_path()," aabb=",bounds," local=",mi.mesh.get_aabb())
	print("MODEL BOUNDS SCAN DONE")
	get_tree().quit()
