extends SceneTree

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var node = load("res://scripts/online_remote_car.gd").new(); root.add_child(node)
	await physics_frame
	node.apply_pose({"seq":1,"position":[10,2,5],"rotation":[0,0,0,1]})
	assert(node.initialized and node.vehicle.global_position.distance_to(Vector3(10,2,5))<.01)
	node.apply_pose({"seq":1,"position":[200,2,5],"rotation":[0,0,0,1]})
	assert(node.target_position==Vector3(10,2,5))
	node.apply_pose({"seq":2,"position":[15,2,5],"rotation":[0,0,0,1]})
	for i in 30: await physics_frame
	assert(node.vehicle.global_position.distance_to(Vector3(15,2,5))<.5)
	print("REMOTE_CAR_INTERPOLATION_OK")
	quit()
