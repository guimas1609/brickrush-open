extends SceneTree

func _initialize() -> void: call_deferred("review")

func review() -> void:
	root.size = Vector2i(1280, 720)
	var menu = load("res://scenes/main_menu.tscn").instantiate(); root.add_child(menu)
	for i in 5: await process_frame
	menu._show_options()
	for i in 5: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/options_resolution_current.png")
	menu._show_online()
	for i in 5: await process_frame
	var lobby = root.get_node("GameSelection").online_lobby
	lobby.peer_id = "p1"; lobby.room_code = "ABCDEF1234567890"
	lobby._on_message({"type":"room", "phase":"lobby", "owner":"p1", "players":[{"id":"p1", "name":"Piloto 1", "ready":false}], "explosion":false})
	assert(not lobby.explosion_toggle.button_pressed and not lobby.explosion_toggle.disabled)
	for i in 5: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/online_explosion_current.png")
	lobby.peer_id = "p2"
	lobby._on_message({"type":"room", "owner":"p1", "players":[], "explosion":true})
	assert(lobby.explosion_toggle.disabled and lobby.explosion_toggle.button_pressed)
	print("OPTIONS AND ONLINE EXPLOSION REVIEW PASSED")
	quit()
