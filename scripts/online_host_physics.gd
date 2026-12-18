extends Node

const SEND_INTERVAL := 1.0 / 30.0
const COMMAND_TIMEOUT_MS := 350
const SNAP_DISTANCE := 4.0
const HISTORY_LIMIT := 32
const CORRECTION_TIME := 0.1
const POSITION_DEADZONE := 0.15
const ANGLE_DEADZONE := deg_to_rad(2.0)

var race: Node
var cars: Dictionary = {}
var progress: Dictionary = {}
var commands: Dictionary = {}
var impacts: Dictionary = {}
var snapshot: Dictionary = {}
var history: Array[Dictionary] = []
var correction_velocity := Vector3.ZERO
var correction_angular := Vector3.ZERO
var correction_time := 0.0
var pending_ack: Dictionary = {}
var last_ack := 0
var sequence := 0
var last_snapshot := 0
var last_impact := 0
var last_reset := -1
var elapsed := 0.0
var reset_pending := false
var reset_sent := 0

func _ready() -> void:
	race.lobby.host_physics_message.connect(_receive)
	if not race.is_host: return
	cars[race.lobby.peer_id] = race.session.car
	for id in race.remote_cars: cars[id] = race.remote_cars[id].vehicle
	for i in race.bots.size(): cars["bot-%d" % i] = race.bots[i]
	for id in cars:
		progress[id] = {"expected": 0, "lap": 0, "running": false, "safe": -1, "reset_at": -1000}
		impacts[id] = {"seq": 0, "strength": 0.0}
		cars[id].impact.connect(_impact.bind(id))
		cars[id].repositioned.connect(_invalidate_lap.bind(id))

func _invalidate_lap(id: String) -> void:
	progress[id].expected = 0
	progress[id].running = false
	if cars[id] == race.session.car:
		race.session.expected_checkpoint = 0
		race.session.lap_running = false

func _impact(strength: float, id: String) -> void:
	impacts[id].seq += 1
	impacts[id].strength = strength

func _physics_process(delta: float) -> void:
	if not race.started or not race.lobby.connecting or race.lobby.room_state.get("phase") != "racing": return
	if race.is_host: _apply_controls()
	else: _reconcile(delta)
	elapsed += delta
	if elapsed < SEND_INTERVAL: return
	elapsed = fmod(elapsed, SEND_INTERVAL)
	sequence += 1
	if race.is_host: _send_state()
	else:
		var driver: DriverInput = race.session.car.driver
		if reset_pending and reset_sent == 0: reset_sent = sequence
		race.lobby.send_host_physics({"type": "race_input", "seq": sequence,
			"controls": [driver.steering, driver.throttle, driver.brake, driver.handbrake],
			"reset": reset_sent == sequence})
		_history_sample(sequence)

func _apply_controls() -> void:
	var now := Time.get_ticks_msec()
	for id in race.remote_cars:
		var car: RacingCar = cars[id]
		var live: bool = race.lobby.room_state.get("players", []).any(func(player): return player.get("id") == id)
		if not live:
			car.freeze = true
			car.collision_layer = 0
			car.collision_mask = 0
			race.remote_cars[id].hide()
			continue
		var command: Dictionary = commands.get(id, {})
		var controls: Array = command.get("controls", []) if now - int(command.get("time", 0)) < COMMAND_TIMEOUT_MS else []
		car.driver.steering = float(controls[0]) if not controls.is_empty() else 0.0
		car.driver.throttle = float(controls[1]) if not controls.is_empty() else 0.0
		car.driver.brake = float(controls[2]) if not controls.is_empty() else 0.7
		car.driver.handbrake = float(controls[3]) if not controls.is_empty() else 0.0
		# Acknowledge on the next host physics tick, after this input had a full
		# simulation tick to affect the car.
		if int(pending_ack.get(id, 0)) > 0:
			command["ack"] = int(pending_ack[id])
			pending_ack.erase(id)
		if not controls.is_empty() and int(command.get("ack", 0)) < int(command.get("seq", 0)):
			pending_ack[id] = int(command.seq)
		var entry: Dictionary = progress[id]
		if car.grounded_wheels >= 2 and car.global_basis.y.dot(Vector3.UP) > 0.5 and race.session.track.is_on_circuit(car.global_position):
			entry.safe = race.session.track.nearest_index(car.global_position)
		if now - int(entry.reset_at) >= 1000 and (bool(command.get("reset", false)) or car.global_position.y < -8.0 or car.broken):
			command["reset"] = false
			entry.reset_at = now
			_reset_car(id)

func _reset_car(id: String) -> void:
	var car: RacingCar = cars[id]
	var entry: Dictionary = progress[id]
	var index: int = entry.safe
	car.reset_to(race._grid_pose(race.players.find_custom(func(player): return player.id == id)) if index < 0 else race.session.track.road_transform(index))
	entry.expected = 0
	entry.running = false

func request_reset() -> void:
	if not reset_pending: reset_pending = true

func checkpoint(car: RacingCar, index: int, forward: bool) -> void:
	var id: Variant = cars.find_key(car)
	if id == null: return
	var entry: Dictionary = progress[id]
	if int(entry.lap) >= int(race.info.laps): return
	if car == race.session.car: race.session._on_checkpoint(index, forward)
	if not forward or index != int(entry.expected):
		entry.expected = 0
		entry.running = false
		if not forward or index != 0: return
	if index == 0:
		if entry.running:
			entry.lap += 1
			if int(entry.lap) == int(race.info.laps):
				if str(id).begins_with("bot-"):
					var bot_index := str(id).trim_prefix("bot-").to_int()
					race.bot_finished[bot_index] = true
					race.lobby.finish_bot(bot_index)
				else: race.lobby.send_host_physics({"type": "host_finish", "id": id})
		entry.running = true
	entry.expected = (index + 1) % 5

func _send_state() -> void:
	var rows: Array = []
	for id in cars:
		if not str(id).begins_with("bot-") and not race.lobby.room_state.get("players", []).any(func(player): return player.get("id") == id): continue
		var car: RacingCar = cars[id]
		var q := car.global_basis.get_rotation_quaternion()
		var impact: Dictionary = impacts[id]
		rows.append({"id": id, "position": _vector(car.global_position),
			"rotation": [q.x, q.y, q.z, q.w], "velocity": _vector(car.linear_velocity),
			"angular": _vector(car.angular_velocity), "reset_epoch": car.reset_epoch,
			"ack": int(commands.get(id, {}).get("ack", 0)), "lap": progress[id].lap,
			"health": car.durability, "impact_seq": impact.seq, "impact": impact.strength})
	race.lobby.send_host_physics({"type": "race_state", "seq": sequence, "cars": rows})

func _receive(data: Dictionary) -> void:
	if race.is_host and data.type == "race_input":
		var id: String = data.id
		if not race.remote_cars.has(id): return
		var previous: Dictionary = commands.get(id, {})
		if int(data.seq) <= int(previous.get("seq", 0)): return
		commands[id] = {"seq": data.seq, "controls": data.controls, "time": Time.get_ticks_msec(),
			"reset": data.reset or previous.get("reset", false), "ack": previous.get("ack", 0)}
	elif not race.is_host and data.type == "race_state" and int(data.seq) > last_snapshot:
		last_snapshot = int(data.seq)
		for row in data.cars:
			if row.id == race.lobby.peer_id:
				row["received"] = Time.get_ticks_msec()
				snapshot = row
			elif race.remote_cars.has(row.id):
				row["seq"] = data.seq
				row["epoch"] = data.race_id
				race.remote_cars[row.id].apply_pose(row)

func _reconcile(delta: float) -> void:
	if snapshot.is_empty(): return
	if Time.get_ticks_msec() - int(snapshot.received) > 400:
		_clear_correction()
		return
	var car: RacingCar = race.session.car
	var epoch := int(snapshot.reset_epoch)
	var position := _read_vector(snapshot.position)
	var velocity := _read_vector(snapshot.velocity)
	var angular := _read_vector(snapshot.angular)
	var q: Array = snapshot.rotation
	var orientation := Quaternion(q[0], q[1], q[2], q[3]).normalized()
	var ack := int(snapshot.get("ack", 0))
	var new_ack := ack > last_ack
	var impact_received := int(snapshot.impact_seq) > last_impact
	var historical := _history_for(ack) if new_ack else {}
	var acknowledged_error := Vector3.ZERO
	var snap_for_error := false
	if new_ack:
		last_ack = ack
		while not history.is_empty() and int(history[0].seq) <= ack: history.pop_front()
		if historical.is_empty():
			_clear_correction()
		else:
			acknowledged_error = position - _read_vector(historical.position)
			snap_for_error = acknowledged_error.length() > SNAP_DISTANCE
	if impact_received:
		_clear_correction()
	if epoch != last_reset or snap_for_error:
		if last_reset >= 0 and epoch != last_reset:
			car.reset_to(Transform3D(Basis(orientation), position))
			car.reset_requested = false
		car.global_transform = Transform3D(Basis(orientation), position)
		car.reset_physics_interpolation()
		car.linear_velocity = velocity
		car.angular_velocity = angular
		_clear_reconciliation()
	elif new_ack and not historical.is_empty() and not impact_received:
		var local_velocity := _read_vector(historical.velocity)
		var local_angular := _read_vector(historical.angular)
		var velocity_delta := velocity - local_velocity
		var horizontal_error := Vector3(acknowledged_error.x, 0.0, acknowledged_error.z)
		if horizontal_error.length() > POSITION_DEADZONE:
			velocity_delta += horizontal_error / CORRECTION_TIME
		velocity_delta.y = 0.0
		correction_velocity = velocity_delta.limit_length(2.0)
		var local_rotation: Array = historical.rotation
		var local_orientation := Quaternion(local_rotation[0], local_rotation[1], local_rotation[2], local_rotation[3]).normalized()
		var rotation_error := (orientation * local_orientation.inverse()).normalized()
		if rotation_error.w < 0.0: rotation_error = -rotation_error
		var angle_error := 2.0 * acos(clampf(rotation_error.w, -1.0, 1.0))
		var angular_delta := angular - local_angular
		if angle_error > ANGLE_DEADZONE:
			var axis := Vector3(rotation_error.x, rotation_error.y, rotation_error.z).normalized()
			if car.grounded_wheels >= 2: axis = Vector3.UP * axis.dot(Vector3.UP)
			angular_delta += axis * angle_error / CORRECTION_TIME
		if car.grounded_wheels >= 2:
			angular_delta.x = 0.0
			angular_delta.z = 0.0
		correction_angular = angular_delta.limit_length(0.5)
		correction_time = CORRECTION_TIME
	if correction_time > 0.0:
		var fraction := minf(delta, correction_time) / CORRECTION_TIME
		var velocity_step := correction_velocity * fraction
		var angular_step := correction_angular * fraction
		if car.grounded_wheels >= 2:
			velocity_step.y = 0.0
			angular_step.x = 0.0
			angular_step.z = 0.0
		car.linear_velocity += velocity_step
		car.angular_velocity += angular_step
		correction_time = maxf(0.0, correction_time - delta)
		if correction_time <= 0.0: _clear_correction()
	last_reset = epoch
	if reset_sent > 0 and int(snapshot.ack) >= reset_sent:
		reset_pending = false
		reset_sent = 0
	car.durability = int(snapshot.health)
	race.session.lap = int(snapshot.lap)
	if impact_received:
		last_impact = int(snapshot.impact_seq)
		car.linear_velocity = velocity
		car.angular_velocity = angular
		car.impact.emit(float(snapshot.impact))
		history.clear()
		_clear_reconciliation()

func _history_sample(seq: int) -> void:
	var car: RacingCar = race.session.car
	var rotation := car.global_basis.get_rotation_quaternion()
	history.append({"seq": seq, "position": _vector(car.global_position), "rotation": [rotation.x, rotation.y, rotation.z, rotation.w],
		"velocity": _vector(car.linear_velocity), "angular": _vector(car.angular_velocity)})
	while history.size() > HISTORY_LIMIT: history.pop_front()

func _history_for(seq: int) -> Dictionary:
	for sample in history:
		if int(sample.seq) == seq: return sample
	return {}

func _clear_correction() -> void:
	correction_velocity = Vector3.ZERO
	correction_angular = Vector3.ZERO
	correction_time = 0.0

func _clear_reconciliation() -> void:
	history.clear()
	_clear_correction()

func _vector(value: Vector3) -> Array:
	return [value.x, value.y, value.z]

func _read_vector(value: Array) -> Vector3:
	return Vector3(value[0], value[1], value[2])
