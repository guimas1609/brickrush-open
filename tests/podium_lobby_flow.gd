extends SceneTree

func _initialize() -> void: call_deferred("review")

func review() -> void:
	var menu = load("res://scenes/main_menu.tscn").instantiate(); root.add_child(menu)
	await process_frame; menu._show_online(); await process_frame
	var lobby = root.get_node("GameSelection").online_lobby
	lobby.peer_id = "p1"
	var state := {"type":"room", "phase":"lobby", "owner":"p1", "players":[], "tournament":{"complete":true, "completed":5, "tracks":["rio","rio","rio","rio","rio"], "standings":[{"name":"ANA", "rank":1, "points":125}, {"name":"BIA", "rank":2, "points":90}]}}
	lobby._on_message(state)
	for i in 4: await process_frame
	assert(lobby.ceremony_shown)
	var shows := 0
	for child in root.get_children():
		if child.get_script() == load("res://scripts/championship_podium.gd"): shows += 1
	assert(shows == 1)
	lobby._on_message(state)
	for i in 4: await process_frame
	shows = 0
	for child in root.get_children():
		if child.get_script() == load("res://scripts/championship_podium.gd"): shows += 1
	assert(shows == 1)
	print("PODIUM LOBBY FLOW PASSED")
	quit()
