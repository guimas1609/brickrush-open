extends SceneTree

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var address := OS.get_environment("BRICK_ROOM_URL")
	if address.is_empty(): address = "http://127.0.0.1:18765"
	var host = load("res://scripts/online_lobby.gd").new(); root.add_child(host)
	host.address.text = address; host.nickname.text = "Host"
	host.grid_toggle.button_pressed = true
	var host_go: Array[float] = []
	host.race_go.connect(func(start_at: float): host_go.append(start_at))
	host._create_room()
	var host_joined := await wait_until(func(): return not host.peer_id.is_empty())
	if not host_joined: print("HOST_JOIN_DEBUG ", host.message.text, " code=", host.room_code, " request=", host.request.get_http_client_status())
	assert(host_joined, "Host should join created room")
	assert(await wait_until(func(): return host.room_state.get("players", []).size() == 1), "Host snapshot should arrive")
	var guest = load("res://scripts/online_lobby.gd").new(); root.add_child(guest)
	guest.address.text = address; guest.nickname.text = "Guest"; guest.code_entry.text = host.room_code
	var guest_go: Array[float] = []
	guest.race_go.connect(func(start_at: float): guest_go.append(start_at))
	guest._join_room()
	assert(await wait_until(func(): return host.room_state.get("players", []).size() == 2 and guest.room_state.get("players", []).size() == 2), "Both clients should see roster")
	host.grid_loaded()
	assert(await wait_until(func(): return host.room_state.get("players", []).any(func(p): return p.get("id") == host.peer_id and p.get("loaded", false))), "Host grid load should be recorded")
	host.request_grid_start()
	assert(await wait_until(func(): return host.message.text.contains("AGUARDE_CARREGAMENTO")), "Early GO should be rejected while guest loads")
	assert(host.room_state.get("phase") == "lobby", "Early GO must leave room in lobby")
	guest.grid_loaded()
	assert(await wait_until(func(): return host.room_state.get("players", []).all(func(p): return p.get("loaded", false) and p.get("ready", false))), "Loaded clients become ready automatically")
	host.grid_race_started.connect(func(_info: Dictionary): host.race_loaded())
	guest.grid_race_started.connect(func(_info: Dictionary): guest.race_loaded())
	host.request_grid_start()
	assert(await wait_until(func(): return not host_go.is_empty() and not guest_go.is_empty()), "Server should send shared GO after both clients load")
	assert(host_go[0] == guest_go[0], "Both clients should receive identical shared start time")
	host.return_to_lobby()
	assert(await wait_until(func(): return host.room_state.get("phase") == "lobby" and guest.room_state.get("phase") == "lobby"), "The same room should return to its grid")
	host.grid_loaded(); guest.grid_loaded()
	assert(await wait_until(func(): return host.room_state.get("players", []).all(func(p): return p.get("loaded", false))), "Both pilots should reload readiness without reloading the room")
	host.request_grid_start()
	assert(await wait_until(func(): return host_go.size() == 2 and guest_go.size() == 2), "Second race should use the same loaded grid")
	assert(host_go[1] == guest_go[1], "Second race should also share its start time")
	host._disconnect(); guest._disconnect(); host.queue_free(); guest.queue_free()
	print("ONLINE_GRID_PROTOCOL_OK")
	quit()

func wait_until(predicate: Callable, timeout_ms: int = 15000) -> bool:
	var deadline := Time.get_ticks_msec() + timeout_ms
	while Time.get_ticks_msec() < deadline:
		if predicate.call(): return true
		await process_frame
	return predicate.call()
