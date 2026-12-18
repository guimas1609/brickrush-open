extends SceneTree

func _initialize() -> void: call_deferred("review")

func review() -> void:
	root.size = Vector2i(1280, 720)
	var menu = load("res://scenes/main_menu.tscn").instantiate(); root.add_child(menu)
	for i in 5: await process_frame
	menu._show_online()
	for i in 5: await process_frame
	var lobby = root.get_node("GameSelection").online_lobby
	lobby.peer_id = "p1"; lobby.room_code = "ABCDEF1234567890"
	lobby._on_message({"type":"room", "owner":"p1", "players":[{"id":"p1", "name":"Piloto 1", "ready":false}], "tournament":{"tracks":["rio","rio_reverse","egypt","egypt_reverse","saturn_reverse"],"completed":0,"complete":false,"standings":[]}})
	lobby._open_tournament()
	for i in 5: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/online_tournament_current.png")
	assert(lobby.tournament_tracks.size() == 10 and lobby.tournament_tracks[4].get_parent().visible)
	assert(not lobby.tournament_tracks[5].get_parent().visible)
	print("ONLINE TOURNAMENT VISUAL PASSED")
	quit()
