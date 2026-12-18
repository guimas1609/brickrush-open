extends SceneTree

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var menu: Control = load("res://scenes/main_menu.tscn").instantiate()
	root.add_child(menu)
	await process_frame
	assert(menu.mode_buttons.size() == 5)
	for i in 5:
		var button: Button = menu.mode_buttons[i]
		button.grab_focus()
		assert(menu.mode_index == i)
		assert(button.get_child_count() >= 4)
	menu.mode_buttons[0].pressed.emit()
	assert(menu.screen == "online")
	assert(is_instance_valid(root.get_node("GameSelection").online_lobby))
	menu._back_to_modes()
	assert(menu.mode_buttons.size() == 5)
	print("MAIN_MENU_MODES_OK")
	quit()
