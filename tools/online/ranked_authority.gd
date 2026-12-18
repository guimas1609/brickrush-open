extends Node
## Dedicated headless simulator for fixed ranked Rio races. Run only on a trusted
## staging/service machine; the bearer token must never be shipped with clients.

const STATE_INTERVAL := 1.0 / 30.0
const MAX_CONTROL_AGE_MS := 350
const LAPS := 3

var socket := WebSocketPeer.new()
var ws_url := ""
var service_token := ""
var track: RacingTrack
var vehicles: Dictionary = {}
var players: Array = []
var controls: Dictionary = {}
var last_input_at: Dictionary = {}
var checkpoints: Dictionary = {}
var safe_indices: Dictionary = {}
var reset_at: Dictionary = {}
var acknowledgements: Dictionary = {}
var finished: Dictionary = {}
var sequence := 0
var elapsed := 0.0
var race_id := ""
var started_at := 0
var race_go_at := 0
var started := false
var failed := false

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.has("--check-only"):
		get_tree().quit(0)
		return
	for i in range(args.size()):
		if args[i] == "--url" and i + 1 < args.size(): ws_url = args[i + 1]
	service_token = OS.get_environment("BRICK_RUSH_OFFICIAL_TOKEN")
	if ws_url.is_empty() or service_token.is_empty():
		push_error("Set BRICK_RUSH_OFFICIAL_TOKEN and pass -- --url wss://host/rooms/1234/authority")
		get_tree().quit(2)
		return
	Engine.physics_ticks_per_second = 120
	GameSelection.ghost_enabled = false
	var tls := TLSOptions.client() if ws_url.begins_with("wss://") else null
	socket.handshake_headers = PackedStringArray(["Authorization: Bearer " + service_token])
	var err := socket.connect_to_url(ws_url, tls)
	if err != OK:
		push_error("Authority WebSocket connection failed: %s" % err)
		get_tree().quit(3)
		return

func _process(delta: float) -> void:
	socket.poll()
	if socket.get_ready_state() == WebSocketPeer.STATE_CLOSED:
		push_error("Authority connection closed; ranked race cannot continue")
		get_tree().quit(4)
	while socket.get_available_packet_count() > 0:
		var parsed: Variant = JSON.parse_string(socket.get_packet().get_string_from_utf8())
		if not parsed is Dictionary: _fail("Invalid service message"); return
		_receive(parsed)
	if started and not failed and Time.get_unix_time_from_system() * 1000.0 >= race_go_at:
		for car: RacingCar in vehicles.values(): car.freeze = false
		started = false
		started_at = race_go_at
	if started_at > 0 and not finished.is_empty() and finished.size() == players.size():
		_send_official_result()

func _physics_process(delta: float) -> void:
	if failed or race_id.is_empty() or started_at <= 0: return
	for id in vehicles:
		if finished.has(id):
			var done: RacingCar = vehicles[id]
			done.driver.throttle = 0.0; done.driver.brake = 0.7
			continue
		var row: Dictionary = controls.get(id, {})
		var safe := Time.get_ticks_msec() - int(last_input_at.get(id, 0)) <= MAX_CONTROL_AGE_MS
		var car: RacingCar = vehicles[id]
		var driver: DriverInput = car.driver
		driver.steering = float(row.get("steering", 0.0)) if safe else 0.0
		driver.throttle = float(row.get("throttle", 0.0)) if safe else 0.0
		driver.brake = float(row.get("brake", 0.7)) if safe else 0.7
		driver.handbrake = float(row.get("handbrake", 0.0)) if safe else 0.0
		if car.grounded_wheels >= 2 and car.global_basis.y.dot(Vector3.UP) > 0.5 and track.is_on_circuit(car.global_position):
			safe_indices[id] = track.nearest_index(car.global_position)
		var now := Time.get_ticks_msec()
		if now - int(reset_at.get(id, -1000)) >= 1000 and (bool(row.get("reset", false)) or car.global_position.y < -8.0 or car.broken):
			var safe_index := int(safe_indices.get(id, -1))
			var slot := maxi(0, players.find_custom(func(player: Dictionary): return str(player.get("id", "")) == id))
			car.reset_to(_grid_pose(slot) if safe_index < 0 else track.road_transform(safe_index))
			checkpoints[id].expected = 0; checkpoints[id].running = false
			reset_at[id] = now
			row["reset"] = false; controls[id] = row
		if not safe:
			var progress: Dictionary = checkpoints[id]
			progress.running = false; progress.expected = 0
			checkpoints[id] = progress
	if not players.is_empty():
		elapsed += delta
		if elapsed >= STATE_INTERVAL:
			elapsed = fmod(elapsed, STATE_INTERVAL)
			_send_state()

func _receive(data: Dictionary) -> void:
	match str(data.get("type", "")):
		"authority_connected":
			socket.send_text(JSON.stringify({"type": "authority_ready"}))
		"race_start":
			if str(data.get("race_id", "")).is_empty() or not data.get("ranked", false): _fail("Received a non-ranked race start"); return
			_begin_race(data)
		"race_input":
			if str(data.get("race_id", "")) != race_id or not vehicles.has(str(data.get("id", ""))): return
			var values: Array = data.get("controls", [])
			if values.size() != 4: return
			var id := str(data.id)
			controls[id] = {"steering": float(values[0]), "throttle": float(values[1]), "brake": float(values[2]), "handbrake": float(values[3])}
			last_input_at[id] = Time.get_ticks_msec()
			acknowledgements[id] = int(data.get("seq", 0))
			controls[id]["reset"] = bool(data.get("reset", false))
		"race_go":
			if str(data.get("race_id", "")) == race_id:
				race_go_at = int(data.get("start_at", 0))
				started = true
		"pilot_loaded": return
		"pilot_abandoned": _abandon_pilot(str(data.get("id", "")))
		"race_abort": _clear_race()
		"room":
			if str(data.get("phase", "")) == "lobby": _clear_race()
		"error":
			_fail("Service rejected authority message: " + str(data.get("code", "unknown")))

func _begin_race(info: Dictionary) -> void:
	_clear_race()
	race_id = str(info.race_id)
	players = info.get("players", [])
	if players.size() != 2: _fail("Ranked race requires exactly two human drivers"); return
	track = preload("res://scripts/cristo_track.gd").new()
	track.name = "OfficialRioTrack"
	get_tree().root.add_child(track)
	await get_tree().process_frame
	await get_tree().process_frame
	var start_gate := track.get_node_or_null("Generated/Checkpoint0") as Node3D
	var gate_index := track.nearest_index(start_gate.global_position if start_gate else track.spawn_transform().origin)
	var identities: Array = GameSelection.identities()
	for i in players.size():
		var player: Dictionary = players[i]
		var id := str(player.get("id", ""))
		if id.is_empty(): _fail("Player id missing from official roster"); return
		var car := preload("res://scenes/f1_car.tscn").instantiate() as RacingCar
		car.name = "RankedDriver_%d" % i
		car.build_default_visuals = false
		var appearance: Dictionary = player.get("appearance", {})
		if identities.size() > 0:
			car.geometry_length_scale = identities[clampi(int(appearance.get("car", 3)), 0, identities.size() - 1)].length_scale
		car.car_contacts_enabled = true
		car.collision_layer = 2; car.collision_mask = 3
		var distance := 6.0 + float(int(i / 2)) * 9.0
		var index := gate_index
		var travelled := 0.0
		while travelled < distance:
			var previous := posmod(index - 1, track.points.size())
			travelled += track.points[index].distance_to(track.points[previous]); index = previous
		var pose: Transform3D = track.road_transform(index)
		pose.origin += pose.basis.x * (-2.5 if i % 2 == 0 else 2.5) - Vector3.UP * 0.2
		car.transform = pose; car.freeze = true
		get_tree().root.add_child(car)
		car.driver.automated = true
		vehicles[id] = car
		controls[id] = {}
		last_input_at[id] = 0
		checkpoints[id] = {"expected": 0, "lap": 0, "running": false, "lap_started": 0, "best_lap_ms": 0}
		safe_indices[id] = -1; reset_at[id] = -1000; acknowledgements[id] = 0
		car.repositioned.connect(_invalidate.bind(id))
	track.checkpoint_crossed_by.connect(_checkpoint)
	socket.send_text(JSON.stringify({"type": "authority_loaded", "race_id": race_id}))

func _checkpoint(car: RacingCar, index: int, forward: bool) -> void:
	var id: Variant = vehicles.find_key(car)
	if id == null or finished.has(id): return
	var progress: Dictionary = checkpoints[id]
	if not forward or index != int(progress.expected):
		progress.expected = 0; progress.running = false
		if not forward or index != 0: checkpoints[id] = progress; return
	if index == 0:
		var now := Time.get_ticks_msec()
		if progress.running:
			progress.lap += 1
			var lap_ms := now - int(progress.lap_started)
			if lap_ms < 1000: checkpoints[id] = progress; return
			if int(progress.best_lap_ms) == 0 or lap_ms < int(progress.best_lap_ms): progress.best_lap_ms = lap_ms
			if progress.lap >= LAPS:
				var position := 1
				for previous in finished.values():
					if int(previous.finished_at) <= now: position += 1
				finished[id] = {"position": position, "best_lap_ms": int(progress.best_lap_ms), "finished_at": now}
		progress.running = true; progress.lap_started = now
	progress.expected = (index + 1) % 5
	checkpoints[id] = progress

func _invalidate(id: String) -> void:
	if checkpoints.has(id):
		checkpoints[id].expected = 0; checkpoints[id].running = false

func _abandon_pilot(id: String) -> void:
	if not vehicles.has(id): return
	var car: RacingCar = vehicles[id]
	car.freeze = true; car.collision_layer = 0; car.collision_mask = 0
	car.queue_free()
	vehicles.erase(id); checkpoints.erase(id); controls.erase(id); last_input_at.erase(id)
	safe_indices.erase(id); reset_at.erase(id); acknowledgements.erase(id)
	players = players.filter(func(player: Dictionary): return str(player.get("id", "")) != id)
	finished.erase(id)

func _send_state() -> void:
	sequence += 1
	var rows: Array = []
	for id in vehicles:
		var car: RacingCar = vehicles[id]
		var q := car.global_basis.get_rotation_quaternion()
		var p: Dictionary = checkpoints[id]
		rows.append({"id": id, "position": _vec(car.global_position), "rotation": [q.x, q.y, q.z, q.w],
			"velocity": _vec(car.linear_velocity), "angular": _vec(car.angular_velocity), "reset_epoch": car.reset_epoch,
			"ack": int(acknowledgements.get(id, 0)), "lap": int(p.lap), "health": car.durability, "impact_seq": 0, "impact": 0.0})
	socket.send_text(JSON.stringify({"type": "race_state", "race_id": race_id, "seq": sequence, "cars": rows}))

func _send_official_result() -> void:
	var finishers: Array = []
	for player: Dictionary in players:
		var id := str(player.id)
		if not finished.has(id): _fail("Missing official finisher data"); return
		finishers.append({"sub": str(player.get("sub", "")), "position": int(finished[id].position), "best_lap_ms": int(finished[id].best_lap_ms)})
	finishers.sort_custom(func(a: Dictionary, b: Dictionary): return a.position < b.position)
	if finishers.is_empty(): return
	socket.send_text(JSON.stringify({"type": "official_result", "race_id": race_id, "finishers": finishers}))
	started_at = -1

func _clear_race() -> void:
	if is_instance_valid(track): track.queue_free()
	for car in vehicles.values(): if is_instance_valid(car): car.queue_free()
	track = null; vehicles.clear(); checkpoints.clear(); controls.clear(); finished.clear(); players.clear()
	safe_indices.clear(); reset_at.clear(); acknowledgements.clear()
	race_id = ""; started_at = 0; race_go_at = 0; started = false; sequence = 0

func _fail(message: String) -> void:
	failed = true; push_error(message); socket.close(1011, message); get_tree().quit(5)

func _vec(value: Vector3) -> Array:
	return [value.x, value.y, value.z]

func _grid_pose(slot: int) -> Transform3D:
	var gate := track.get_node_or_null("Generated/Checkpoint0") as Node3D
	var index := track.nearest_index(gate.global_position if gate else track.spawn_transform().origin)
	var distance := 6.0 + float(int(slot / 2)) * 9.0
	var travelled := 0.0
	while travelled < distance:
		var previous := posmod(index - 1, track.points.size())
		travelled += track.points[index].distance_to(track.points[previous]); index = previous
	var pose: Transform3D = track.road_transform(index)
	pose.origin += pose.basis.x * (-2.5 if slot % 2 == 0 else 2.5) - Vector3.UP * 0.2
	return pose
