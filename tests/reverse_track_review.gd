extends SceneTree

func _initialize() -> void: call_deferred("review")

func review() -> void:
	var selection = root.get_node("GameSelection")
	var map := OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "rio"
	selection.selected_mode = "ai"; selection.selected_map = map; selection.selected_weather = "sun"; selection.selected_rules = "normal"; selection.reverse_track = true; selection.launched_from_menu = true
	var scenes := {"rio":"res://scenes/cristo_technic.tscn", "egypt":"res://scenes/egypt_pyramids.tscn", "saturn":"res://scenes/saturn_race.tscn", "interlagos":"res://scenes/interlagos.tscn"}
	var session = load(scenes[map]).instantiate(); root.add_child(session)
	for i in 30: await process_frame
	var track = session.track
	assert(track.reverse_enabled)
	var gate = track.get_node("Generated/Checkpoint0")
	var direction: Vector3 = gate.get_meta("direction")
	var near: int = track.nearest_index(gate.global_position)
	var forward: Vector3 = (track.points[(near+1)%track.points.size()] - track.points[posmod(near-1,track.points.size())]).normalized()
	assert(forward.dot(direction) > .8)
	assert(int(track.get_node("Generated/Checkpoint1").get_meta("index")) == 4)
	assert(int(track.get_node("Generated/Checkpoint4").get_meta("index")) == 1)
	var grid = session.get_node("AiGrid")
	assert(grid.cars.size() == 9)
	for i in range(5):
		session._on_checkpoint(i, true)
	session._on_checkpoint(0, true)
	assert(session.lap == 1)
	print("REVERSE TRACK REVIEW PASSED: ", map)
	quit()
