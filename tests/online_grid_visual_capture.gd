extends Node

class FakeLobby extends Node:
	signal remote_pose_received(info: Dictionary)
	signal room_updated(info: Dictionary)
	signal connection_lost
	signal race_go(start_at: float)
	signal grid_race_started(info: Dictionary)
	signal remote_rev_received(info: Dictionary)
	var peer_id := "host"
	var room_code := "0427"
	var grid_room := true
	var connecting := true
	var server_clock_offset_ms := 0.0
	var room_state := {"owner":"host", "phase":"lobby", "map":"rio", "weather":"sun", "bots":0, "ghost":true, "grid_room":true, "players":[{"id":"host", "name":"PILOTO", "slot":0, "loaded":true, "ready":true, "appearance":{}}, {"id":"guest", "name":"AMIGO", "slot":1, "loaded":true, "ready":true, "appearance":{}}]}
	func race_loaded() -> void: pass
	func grid_loaded() -> void: pass
	func send_appearance() -> void: pass
	func send_grid_rev(_value: float) -> void: pass
	func request_grid_start() -> void: pass
	func send_pose(_p: Vector3, _r: Quaternion, _v: Vector3, _reset_epoch: int = 0, _length_scale: float = 1.0) -> void: pass
	func send_bot_pose(_i: int, _p: Vector3, _r: Quaternion, _v: Vector3) -> void: pass
	func finish_bot(_i: int) -> void: pass

func _ready() -> void: call_deferred("run")

func run() -> void:
	var root_viewport := get_tree().root
	root_viewport.size = Vector2i(1280, 720)
	var lobby := FakeLobby.new(); root_viewport.add_child(lobby)
	var selection = get_node("/root/GameSelection")
	selection.online_lobby = lobby
	selection.online_race_info = {"grid_room":true, "owner":"host", "players":lobby.room_state.players, "bots":0, "laps":3, "start_at":0, "map":"rio", "weather":"sun", "ghost":true}
	selection.selected_mode = "online"; selection.selected_map="rio"; selection.selected_weather="sun"; selection.launched_from_menu = true
	var session: Node = load("res://scenes/cristo_technic.tscn").instantiate(); root_viewport.add_child(session)
	for i in 100: await get_tree().process_frame
	var race: Node = session.get_node("OnlineRaceTest")
	assert(race.remote_cars.size() == 1 and session.car.freeze and session.car.start_rev_enabled)
	var guest_remote: Node = race.remote_cars["guest"]
	lobby.remote_rev_received.emit({"id":"guest", "value":1.0})
	assert(guest_remote.vehicle.start_rev_enabled and guest_remote.wait_engine.playing and guest_remote.wait_engine.volume_db > -80.0, "Remote grid rev should drive a proximity engine loop")
	await RenderingServer.frame_post_draw
	root_viewport.get_texture().get_image().save_png("res://build/online_grid_waiting_current.png")
	race._toggle_garage()
	for i in 3: await get_tree().process_frame
	get_tree().paused = false; session.pause_menu.hide()
	await RenderingServer.frame_post_draw
	root_viewport.get_texture().get_image().save_png("res://build/online_grid_cosmetic_current.png")
	race._discard_garage_draft()
	race._on_grid_race_started({"players":lobby.room_state.players, "owner":"host", "map":"rio", "weather":"sun"})
	race.info["start_at"] = Time.get_unix_time_from_system() * 1000.0 + 5000.0
	while not race.started: await get_tree().process_frame
	assert(race.started and guest_remote.wait_engine.volume_db <= -80.0, "Green should start race and stop waiting rev audio")
	get_tree().paused = false; session.pause_menu.hide()
	await RenderingServer.frame_post_draw
	root_viewport.get_texture().get_image().save_png("res://build/online_grid_lights_current.png")
	print("ONLINE_GRID_VISUAL_CAPTURE_OK")
	get_tree().quit()
