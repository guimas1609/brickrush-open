extends Node

signal contact_applied(sequence: int, car: RacingCar, delta_velocity: Vector3)

const BUFFER_MS := 150.0
const MAX_SAMPLE_GAP_MS := 250.0
const MAX_BUFFER_MS := 500.0
const HALF_BOX := RacingCar.BODY_BOX_SIZE * 0.5

var race: Node
var local_cars: Dictionary = {}
var samples: Dictionary = {}
var previous: Dictionary = {}
var active_pairs: Dictionary = {}
var sequence := 0
var last_received := 0
var evaluated_at := 0.0
var pending: Array[Dictionary] = []

func _ready() -> void:
	local_cars[race.lobby.peer_id] = race.session.car
	for i in race.bots.size(): local_cars["bot-%d" % i] = race.bots[i]
	race.lobby.collision_received.connect(_receive)

func record_remote(data: Dictionary) -> void:
	if not race.is_host: return
	var p: Array = data.position
	var q: Array = data.rotation
	var v: Array = data.velocity
	var half := HALF_BOX
	half.z *= float(data.get("length_scale", 1.0))
	_record(str(data.id), float(data.get("sample_time", data.server_time)), Vector3(p[0], p[1], p[2]), Quaternion(q[0], q[1], q[2], q[3]), Vector3(v[0], v[1], v[2]), int(data.reset_epoch), half)

func _record(id: String, time: float, position: Vector3, rotation: Quaternion, velocity: Vector3, epoch: int, half: Vector3) -> void:
	var history: Array = samples.get_or_add(id, [])
	if not history.is_empty():
		if epoch < int(history.back().epoch): return
		if epoch != int(history.back().epoch): history.clear()
		elif time <= float(history.back().time): return
	history.append({"time": time, "position": position, "rotation": rotation.normalized(), "velocity": velocity, "epoch": epoch, "half": half})
	while history.size() > 64: history.pop_front()

func _physics_process(_delta: float) -> void:
	if not race.started or not race.lobby.connecting or race.lobby.room_state.get("phase") != "racing":
		pending.clear()
		return
	for event in pending:
		for result in event.cars:
			var car: RacingCar = local_cars.get(result.id)
			if not is_instance_valid(car) or car.reset_epoch != int(result.reset_epoch): continue
			var velocity: Array = result.delta
			var delta_velocity := Vector3(velocity[0], velocity[1], velocity[2])
			var boundary: Array = result.get("boundary", [])
			if boundary.size() == 3:
				var outward := delta_velocity.normalized()
				var contact_position := Vector3(boundary[0], boundary[1], boundary[2])
				var penetration := (contact_position - car.global_position).dot(outward)
				if penetration > 0.0 and penetration <= 18.0:
					car.global_position += outward * (penetration + 0.05)
					car.reset_physics_interpolation()
					var exit_speed := (car.linear_velocity + delta_velocity).dot(outward)
					if exit_speed < 0.5: delta_velocity += outward * (0.5 - exit_speed)
			car.apply_synchronized_contact(delta_velocity, float(event.strength), float(result.contact_z))
			contact_applied.emit(int(event.seq), car, delta_velocity)
	pending.clear()
	if not race.is_host: return
	var now := Time.get_unix_time_from_system() * 1000.0 + float(race.lobby.pose_clock_offset_ms)
	for id in local_cars:
		var car: RacingCar = local_cars[id]
		var half := HALF_BOX
		half.z *= car.geometry_length_scale
		_record(id, now, car.global_position, car.global_basis.get_rotation_quaternion(), car.linear_velocity, car.reset_epoch, half)
	var available: Dictionary = {}
	var target_time := now - BUFFER_MS
	for id in samples:
		if not local_cars.has(id) and not race.lobby.room_state.get("players", []).any(func(player): return player.get("id") == id): continue
		var history: Array = samples[id]
		var latest := float(history.back().time)
		if latest < now - MAX_BUFFER_MS: continue
		available[id] = history
		target_time = minf(target_time, latest)
	if target_time <= evaluated_at: return
	evaluated_at = target_time
	var current: Dictionary = {}
	for id in available:
		var sample := _sample(available[id], target_time)
		if not sample.is_empty(): current[id] = sample
	_evaluate(current)
	previous = current

func _sample(history: Array, time: float) -> Dictionary:
	while history.size() > 2 and float(history[1].time) < time: history.pop_front()
	if history.size() < 2 or time < float(history[0].time) or time > float(history[1].time): return {}
	var a: Dictionary = history[0]
	var b: Dictionary = history[1]
	var gap := float(b.time) - float(a.time)
	if gap > MAX_SAMPLE_GAP_MS: return {}
	var weight := (time - float(a.time)) / gap
	return {"position": (a.position as Vector3).lerp(b.position, weight),
		"basis": Basis((a.rotation as Quaternion).slerp(b.rotation, weight)),
		"velocity": (a.velocity as Vector3).lerp(b.velocity, weight),
		"epoch": b.epoch, "half": b.half}

func _evaluate(current: Dictionary) -> void:
	var ids := current.keys()
	ids.sort()
	for i in ids.size():
		for j in range(i + 1, ids.size()):
			var a: Dictionary = current[ids[i]]
			var b: Dictionary = current[ids[j]]
			var old_a: Dictionary = previous.get(ids[i], a)
			var old_b: Dictionary = previous.get(ids[j], b)
			var key := "%s/%s" % [ids[i], ids[j]]
			if old_a.epoch != a.epoch or old_b.epoch != b.epoch:
				active_pairs.erase(key)
				continue
			var contact := swept_contact(old_a.position - old_b.position, a, b)
			var already_touching := active_pairs.has(key)
			if contact.get("overlap", false): active_pairs[key] = true
			else: active_pairs.erase(key)
			if contact.is_empty() or already_touching: continue
			var normal: Vector3 = contact.normal
			var approach := -(a.velocity as Vector3 - b.velocity as Vector3).dot(normal)
			var speed := clampf(approach * 0.65 + minf(float(contact.depth) * 5.0, 3.0), 0.0, 180.0)
			if speed < 0.15:
				active_pairs.erase(key)
				continue
			sequence += 1
			var entry: float = contact.entry
			var position_a: Vector3 = (old_a.position as Vector3).lerp(a.position, entry)
			var position_b: Vector3 = (old_b.position as Vector3).lerp(b.position, entry)
			var separation: float = maxf(0.0, _extent(a, normal) + _extent(b, normal) - (position_a - position_b).dot(normal)) * 0.5
			race.lobby.send_collision(sequence, [
				_response(ids[i], a, normal * speed, contact.offset, position_a + normal * separation),
				_response(ids[j], b, -normal * speed, -contact.offset, position_b - normal * separation),
			], clampf(speed / 15.0, 0.0, 1.0))

static func swept_contact(start: Vector3, a: Dictionary, b: Dictionary) -> Dictionary:
	var end: Vector3 = a.position - b.position
	var movement := end - start
	var axes: Array[Vector3] = [Vector3.UP]
	for basis: Basis in [a.basis, b.basis]:
		for axis: Vector3 in [basis.x, basis.z]:
			axis.y = 0.0
			if axis.length_squared() > 0.001: axes.append(axis.normalized())
	var entry := 0.0
	var exit := 1.0
	var entry_axis := Vector3.ZERO
	var overlap := true
	var depth := INF
	var shallow_axis := Vector3.RIGHT
	for axis in axes:
		var radius := _extent(a, axis) + _extent(b, axis)
		var offset := start.dot(axis)
		var step := movement.dot(axis)
		var penetration := radius - absf(end.dot(axis))
		if penetration < 0.0: overlap = false
		if axis != Vector3.UP and penetration < depth:
			depth = penetration
			shallow_axis = axis if end.dot(axis) >= 0.0 else -axis
		if absf(step) < 0.0001:
			if absf(offset) > radius: return {}
			continue
		var first := (-radius - offset) / step
		var last := (radius - offset) / step
		if minf(first, last) > entry:
			entry = minf(first, last)
			entry_axis = -axis if step > 0.0 else axis
		exit = minf(exit, maxf(first, last))
		if entry > exit: return {}
	var normal := shallow_axis if entry_axis == Vector3.ZERO or absf(entry_axis.y) > 0.5 else entry_axis
	return {"normal": normal, "overlap": overlap, "depth": maxf(depth, 0.0) if overlap else 0.0, "offset": start.lerp(end, entry), "entry": entry}

static func _extent(pose: Dictionary, axis: Vector3) -> float:
	var basis: Basis = pose.basis
	var half: Vector3 = pose.half
	return absf(axis.dot(basis.x)) * half.x + absf(axis.dot(basis.y)) * half.y + absf(axis.dot(basis.z)) * half.z

func _response(id: String, sample: Dictionary, delta: Vector3, offset: Vector3, boundary: Vector3) -> Dictionary:
	var basis: Basis = sample.basis
	return {"id": id, "reset_epoch": sample.epoch, "delta": [delta.x, delta.y, delta.z], "contact_z": clampf(-offset.dot(basis.z) * 0.5, -4.0, 4.0), "boundary": [boundary.x, boundary.y, boundary.z]}

func _receive(event: Dictionary) -> void:
	var incoming := int(event.seq)
	if incoming <= last_received: return
	last_received = incoming
	pending.append(event)
