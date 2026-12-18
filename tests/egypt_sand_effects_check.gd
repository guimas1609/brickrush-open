extends SceneTree

func _initialize() -> void:
	call_deferred("check")

func check() -> void:
	root.size = Vector2i(1280, 720)
	var session: Node3D = load("res://scenes/egypt_pyramids.tscn").instantiate()
	root.add_child(session)
	for frame in 90:
		await process_frame
	var bridges := get_nodes_in_group("egypt_stone_bridge")
	assert(bridges.size()==1, "Sector 3 must contain the stone bridge.")
	var tire_overlays: Array[Node] = session.car.find_children("EgyptSandOnTire_*", "MeshInstance3D", true, false)
	assert(tire_overlays.size() == 4, "Each tire needs its independent sand overlay.")
	var passage: CPUParticles3D = session.find_child("DunePassageDust", true, false)
	assert(passage==null,"Stone bridge must not emit the old dune dust.")
	print("EGYPT_SAND_EFFECTS_OK tires=", tire_overlays.size(), " stone_bridge_no_dune_dust=true")
	quit()
