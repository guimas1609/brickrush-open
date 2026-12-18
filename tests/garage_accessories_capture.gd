extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	root.size = Vector2i(1280, 720)
	var menu: Node = load("res://scenes/main_menu.tscn").instantiate()
	root.add_child(menu)
	menu._show_customization()
	var garage: Control = menu.customization
	for frame in 10: await process_frame
	garage.roof_accessory = 1
	garage.fire = true
	for toggle in garage.find_children("*", "CheckBox", true, false):
		if toggle.text == "FOGO AO REDOR DO CARRO": toggle.set_pressed_no_signal(true)
	garage.icon_path = ProjectSettings.globalize_path("res://assets/ui/previews/cars/p16lego.png")
	garage._build_preview()
	for frame in 15: await process_frame
	for scroll in garage.find_children("*", "ScrollContainer", true, false):
		scroll.scroll_vertical = int(scroll.get_v_scroll_bar().max_value)
	await process_frame
	var cosmetics: Node = garage.preview_car.get_node_or_null("GarageCosmetics")
	if cosmetics == null:
		for child in garage.preview_car.get_children():
			if child.get_script() == load("res://scripts/garage_cosmetics.gd"): cosmetics = child
	assert(cosmetics != null and not cosmetics.has_node("GarageIcon") and not cosmetics.has_node("RoofAccessory") and cosmetics.flames.size() == 8)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/garage_accessories_current.png")
	print("GARAGE_ACCESSORIES_OK")
	quit()
