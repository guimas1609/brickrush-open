extends SceneTree

class FakeLobby extends Node:
	signal remote_pose_received(info: Dictionary)
	signal room_updated(info: Dictionary)
	signal connection_lost
	signal race_go(start_at: float)
	var peer_id := "host"
	var room_state := {"owner":"host"}
	var connecting := true
	var server_clock_offset_ms := 0.0
	func race_loaded() -> void: pass
	func send_pose(_p: Vector3, _r: Quaternion, _v: Vector3) -> void: pass
	func send_bot_pose(_i: int, _p: Vector3, _r: Quaternion, _v: Vector3) -> void: pass
	func finish_bot(_i: int) -> void: pass

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	root.size = Vector2i(1280,720)
	var lobby := FakeLobby.new(); root.add_child(lobby)
	var selection := root.get_node("GameSelection")
	selection.online_lobby = lobby
	selection.online_race_info = {"owner":"host", "players":[{"id":"host","name":"Piloto"},{"id":"guest","name":"Amigo"}], "bots":2, "laps":3, "start_at":0}
	selection.selected_mode = "online"; selection.selected_map="rio"; selection.selected_weather="sun"; selection.launched_from_menu = true
	var session: Node = load("res://scenes/cristo_technic.tscn").instantiate(); root.add_child(session)
	for i in 90: await process_frame
	var race: Node = session.get_node("OnlineRaceTest")
	assert(race.bots.size() == 2 and session.car.freeze)
	for bot in race.bots: assert(bot.freeze and bot.global_position.distance_to(session.car.global_position) > 4.0)
	race.info["start_at"] = Time.get_unix_time_from_system() * 1000.0 + 3800.0
	for i in 2: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/online_start_current.png")
	print("ONLINE_GRID_START_OK")
	quit()
