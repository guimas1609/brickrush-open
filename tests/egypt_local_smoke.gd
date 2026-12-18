extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	root.size = Vector2i(1280,720)
	var selection: Node=root.get_node("GameSelection")
	selection.set("selected_mode","local")
	selection.set("selected_map","egypt")
	selection.set("selected_weather","sunset")
	selection.set("selected_car",3)
	selection.set("selected_laps",5)
	selection.set("launched_from_menu",true)
	var session: Node3D=load("res://scenes/egypt_pyramids.tscn").instantiate() as Node3D
	root.add_child(session)
	for frame in range(3): await process_frame
	assert(session.duo != null,"Local Egypt did not create player 2")
	quit()
