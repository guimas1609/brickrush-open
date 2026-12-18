extends SceneTree

func _initialize() -> void: call_deferred("review")

func wait_until(condition: Callable, timeout := 12000) -> bool:
	var deadline := Time.get_ticks_msec() + timeout
	while not condition.call() and Time.get_ticks_msec() < deadline: await process_frame
	return condition.call()

func review() -> void:
	var host = load("res://scripts/online_lobby.gd").new(); root.add_child(host)
	var guest = load("res://scripts/online_lobby.gd").new(); root.add_child(guest)
	var server := OS.get_environment("BRICK_ROOM_URL")
	if server.is_empty(): server = "http://127.0.0.1:18765"
	for lobby in [host, guest]: lobby.address.text = server
	host.nickname.text = "Ana"; guest.nickname.text = "Bia"
	host._create_room()
	var connected := await wait_until(func(): return host.room_state.get("players", []).size() == 1)
	if not connected: print("HOST CONNECTION FAILED: ", host.message.text, " ", host.room_code); quit(1); return
	guest.code_entry.text = host.room_code; guest._join_room()
	assert(await wait_until(func(): return host.room_state.get("players", []).size() == 2))
	host.socket.send_text(JSON.stringify({"type":"explosion", "enabled":false}))
	assert(await wait_until(func(): return host.room_state.get("explosion", true) == false and guest.room_state.get("explosion", true) == false))
	var race_events: Array = []
	guest.race_started.connect(func(info: Dictionary): race_events.append(info))
	host.socket.send_text(JSON.stringify({"type":"tournament", "tracks":["rio","egypt_reverse","rio","saturn","interlagos"]}))
	assert(await wait_until(func(): return host.room_state.get("tournament") is Dictionary))
	host._toggle_ready(); guest._toggle_ready()
	assert(await wait_until(func(): return host.room_state.get("players", []).all(func(p): return p.ready)))
	host._start_race()
	assert(await wait_until(func(): return not host.race_id.is_empty() and not guest.race_id.is_empty()))
	assert(not race_events.is_empty() and race_events.back().get("explosion", true) == false)
	host.finish_race(); guest.finish_race()
	assert(await wait_until(func(): return host.room_state.get("can_advance", false)))
	host.return_to_lobby()
	assert(await wait_until(func(): return host.room_state.get("phase", "") == "lobby" and host.room_state.get("tournament", {}).get("completed", 0) == 1))
	guest._disconnect()
	assert(await wait_until(func(): return host.room_state.get("players", []).size() == 1))
	guest._join_room()
	assert(await wait_until(func(): return host.room_state.get("players", []).size() == 2))
	assert(host.room_state.tournament.standings.size() == 2)
	assert(host.room_state.tournament.next_map == "egypt_reverse")
	host._toggle_ready(); guest._toggle_ready()
	assert(await wait_until(func(): return host.room_state.get("players", []).all(func(p): return p.ready)))
	var previous: String = host.race_id
	host._start_race()
	assert(await wait_until(func(): return host.race_id != previous and guest.race_id == host.race_id))
	assert(host.room_state.map == "egypt_reverse")
	print("ONLINE TOURNAMENT INTEGRATION PASSED")
	host._disconnect(); guest._disconnect(); quit()
