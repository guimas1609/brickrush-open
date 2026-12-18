extends SceneTree

func _initialize() -> void:
	call_deferred("verify")

func verify() -> void:
	var selection: Node = root.get_node("GameSelection")
	selection.set("selected_mode", "spectator")
	selection.set("selected_map", "rio")
	selection.set("selected_weather", "sun")
	selection.set("selected_car", 3)
	selection.set("launched_from_menu", true)
	var session := load("res://scenes/cristo_technic.tscn").instantiate() as Node3D
	root.add_child(session)
	for frame in range(3):
		await process_frame
	var grid := session.get_node_or_null("AiGrid") as AiGrid
	assert(grid != null and grid.spectator, "O modo espectador nao foi criado")
	assert(grid.cars.size() == 9, "O espectador deve assistir dez carros no total")
	assert(session.car.get_node_or_null("PrototypeAI") != null, "O carro principal deve ser controlado pela IA")
	assert(session.cameras.car == session.car, "A camera deve iniciar no primeiro piloto")
	print("SPECTATOR_OK")
	quit()
