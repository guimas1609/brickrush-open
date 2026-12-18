extends SceneTree

func _initialize() -> void: call_deferred("run")

func run() -> void:
	root.size=Vector2i(1280,720)
	var menu=load("res://scenes/main_menu.tscn").instantiate(); root.add_child(menu)
	for i in 8: await process_frame
	menu._show_online()
	for i in 8: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/online_lobby_entrance_after.png")
	var lobby=menu.menu_screen.find_child("OnlineLobby",true,false)
	if lobby == null:
		for child in menu.menu_screen.get_children():
			if child.get_script() == load("res://scripts/online_lobby.gd"): lobby=child
	assert(lobby != null)
	lobby.peer_id="p1"; lobby.room_code="1234"; lobby.race_available=true
	var players: Array[Dictionary] = []
	for index in 15: players.append({"id":"p%d" % (index + 1),"name":"Piloto %02d" % (index + 1),"ready":true})
	lobby._on_message({"type":"room","owner":"p1","phase":"lobby","map":"rio","weather":"sun","bots":0,"players":players})
	assert(lobby.player_list.text.contains("15 / 15"))
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	image.save_png("res://build/online_lobby_room_after.png")
	image.save_png("res://build/online_lobby_current.png")
	print("ONLINE_LOBBY_VISUAL_OK")
	quit()
