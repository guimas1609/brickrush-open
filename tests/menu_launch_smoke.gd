extends SceneTree

func _initialize() -> void:
	call_deferred("smoke")

func smoke() -> void:
	var selection: Node = root.get_node("GameSelection")
	selection.selected_map = "rio"
	selection.selected_weather = "rain"
	selection.selected_car = selection.index_for("c19lego")
	selection.launched_from_menu = true
	var rio: Node = load("res://scenes/cristo_technic.tscn").instantiate()
	root.add_child(rio)
	for frame in 90: await process_frame
	print("MENU_RIO_SMOKE started=", rio.started, " car=", rio.assembly.identity.prototype_name, " weather=", rio.weather_profiles[rio.weather_index].display_name)
	rio.queue_free()
	for frame in 4: await process_frame
	selection.selected_map = "egypt"
	selection.selected_weather = "storm"
	selection.selected_car = selection.index_for("p16lego")
	selection.launched_from_menu = true
	var egypt: Node = load("res://scenes/egypt_pyramids.tscn").instantiate()
	root.add_child(egypt)
	for frame in 90: await process_frame
	print("MENU_EGYPT_SMOKE car=", egypt.assembly.identity.prototype_name, " wheels=", egypt.car.grounded_wheels, " circuit=", egypt.track.is_on_circuit(egypt.car.position))
	quit()
