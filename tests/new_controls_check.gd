extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var menu: Node = load("res://scenes/main_menu.tscn").instantiate(); root.add_child(menu)
	await process_frame
	assert(InputMap.has_action("handbrake") and InputMap.has_action("look_back"))
	menu.queue_free(); await process_frame
	var selection := root.get_node("GameSelection")
	selection.selected_mode = "training"; selection.launched_from_menu = true
	var session: Node = load("res://scenes/cristo_technic.tscn").instantiate(); root.add_child(session)
	for i in 90: await process_frame
	Input.action_press("handbrake")
	for i in 5: await physics_frame
	assert(session.car.driver.handbrake > 0.9)
	Input.action_release("handbrake")
	for i in 5: await physics_frame
	assert(session.car.driver.handbrake < 0.01)
	var forward: Vector3 = -session.cameras.chase.global_basis.z
	Input.action_press("look_back")
	for i in 40: await process_frame
	var backward: Vector3 = -session.cameras.chase.global_basis.z
	assert(forward.dot(backward) < 0.0)
	Input.action_release("look_back")
	print("NEW_CONTROLS_OK")
	quit()
