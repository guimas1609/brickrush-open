extends SceneTree
func _initialize() -> void: call_deferred("review")
func review() -> void:
	root.size = Vector2i(1280, 720)
	var menu = load("res://scenes/main_menu.tscn").instantiate(); root.add_child(menu)
	for i in 5: await process_frame
	menu._show_online(); await process_frame
	var lobby = root.get_node("GameSelection").online_lobby; lobby.peer_id = "p1"; lobby.room_code = "0427"; lobby.race_available = true
	var players := []; var standings := []
	for i in 15:
		players.append({"id":"p%d" % (i+1),"name":"Piloto %d" % (i+1),"ready":true})
		standings.append({"id":"p%d" % (i+1),"name":"Piloto %d" % (i+1),"rank":i+1,"points":25-i})
	lobby._on_message({"type":"room","phase":"lobby","owner":"p1","players":players,"explosion":false,"tournament":{"tracks":["rio","egypt","saturn","interlagos","rio"],"completed":1,"complete":false,"standings":standings}})
	for i in 5: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/online_room_full_current.png")
	print("ONLINE ROOM FULL VISUAL PASSED"); quit()
