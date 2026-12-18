class_name PrototypeAI
extends Node

var car: RacingCar
var track: RacingTrack
var other: RacingCar
var target_speed: float = 0
var blocked_time: float = 0
var off_track_time: float = 0
var nearest: int = 0
var last_safe_index: int = 0
var completed_circuits: int = 0
var travel: float = 0
var last_position: Vector3
var recovery_count: int = 0
var expected_checkpoint: int = 0
var lap_running: bool = false
var has_nearest := false
var passing_side := 1.0
var navigation_tick := 0
var rivals: Array[RacingCar] = []
var planned_target := Vector3.ZERO
var planned_following := false
var lane_offset := 0.0
var saturn_track := false
var checkpoint_offsets: Array[int] = []
var checkpoint_route_start := 0
var route_distances := PackedFloat32Array()

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	car.driver.automated = true
	saturn_track = track.get_script().resource_path.ends_with("saturn_track.gd")
	if saturn_track: lane_offset = passing_side * 3.0
	last_position = car.global_position
	planned_target = car.global_position - car.global_basis.z * 8.0
	track.checkpoint_crossed_by.connect(_checkpoint)
	_build_checkpoint_offsets()
	_build_route_distances()
	car.repositioned.connect(func() -> void:
		blocked_time = 0.0
		off_track_time = 0.0
		nearest = _nearest_in_checkpoint_sector()
		has_nearest = true
		planned_target = car.global_position - car.global_basis.z * 8.0
		car.driver.throttle = 0.0
		car.driver.brake = 0.0
		car.driver.steering = 0.0
	)

func _physics_process(delta: float) -> void:
	if car.control_locked:
		car.driver.throttle = 0.0; car.driver.brake = 0.0; car.driver.steering = 0.0
		return
	# Steering is held between navigation samples. This cuts the most expensive
	# per-car track search in half without making controls visibly less smooth.
	navigation_tick = (navigation_tick + 1) % 2
	if navigation_tick != 0:
		_apply_controls(delta)
		_update_recovery(delta)
		return
	travel += car.global_position.distance_to(last_position)
	last_position = car.global_position
	var points := track.points
	var best := INF
	var search_radius := points.size() if not has_nearest else mini(6,points.size())
	var search_origin := nearest
	for offset: int in range(-search_radius,search_radius+1):
		var i: int = posmod(search_origin+offset,points.size())
		var next := points[(i+1)%points.size()]
		var segment := next-points[i]
		var fraction := clampf((car.global_position-points[i]).dot(segment)/maxf(segment.length_squared(),0.001),0.0,1.0)
		var projected := points[i]+segment*fraction
		var distance := car.global_position.distance_squared_to(projected)
		if distance<best:
			best = distance
			nearest = i
	has_nearest = true
	if car.grounded_wheels >= 2 and track.is_on_circuit(car.global_position):
		last_safe_index = nearest
	var speed := car.linear_velocity.length()
	# Look well beyond the nose of the car. The old short lookahead made bots
	# discover corners too late, then over-correct into the walls.
	var a := (_point_at_distance(route_distances[nearest] + 28.0) - points[nearest]).normalized()
	var b := (_point_at_distance(route_distances[nearest] + 72.0) - _point_at_distance(route_distances[nearest] + 38.0)).normalized()
	var turn := absf(a.signed_angle_to(b,Vector3.UP))
	# Predict each bend by distance and turn its speed limit into a braking
	# envelope: v_allowed = sqrt(v_curve² + 2*a*d). Reaction distance is removed
	# before applying the available braking distance.
	var braking_speed_limit := 66.0
	var wheelbase_brake_distance := clampf(speed * 1.8, 24.0, 104.0)
	for probe_distance in [0.0, 24.0, 48.0, 76.0, wheelbase_brake_distance]:
		var route_distance := route_distances[nearest] + float(probe_distance)
		var p0 := _point_at_distance(route_distance)
		var p1 := _point_at_distance(route_distance + 8.0)
		var p2 := _point_at_distance(route_distance + 17.0)
		var curve_turn := absf((p1-p0).normalized().signed_angle_to((p2-p1).normalized(), Vector3.UP))
		var curve_speed := lerpf(70.0, 34.0, clampf(curve_turn / 0.62, 0.0, 1.0))
		var effective_braking_distance := maxf(0.0, float(probe_distance) - speed * 0.35)
		var allowed_speed := sqrt(curve_speed * curve_speed + 2.0 * 22.0 * effective_braking_distance)
		braking_speed_limit = minf(braking_speed_limit, allowed_speed)
	var lookahead_distance := lerpf(10.0, 38.0, clampf(speed / 62.0, 0.0, 1.0))
	lookahead_distance *= lerpf(1.0, 0.62, clampf(turn / 0.56, 0.0, 1.0))
	var target_distance := route_distances[nearest] + lookahead_distance
	var target_index := _index_at_distance(target_distance)
	var target := _point_at_distance(target_distance)
	# The bot can be fast on a straight, but brakes earlier for a bend rather
	# than attempting a last-second, high-speed steering correction.
	# The player can reach roughly 200 km/h on the long open sections. Give the
	# intermediate field comparable straight-line pace, reserving braking for
	# genuine bends instead of imposing an artificial low ceiling.
	var grip_factor := 1.0
	var race_session := car.get_parent()
	if race_session and "weather_profiles" in race_session and "weather_index" in race_session:
		var profiles: Array = race_session.get("weather_profiles")
		var weather_index: int = clampi(int(race_session.get("weather_index")), 0, profiles.size()-1)
		if not profiles.is_empty():
			var wetness := float(profiles[weather_index].get("wetness"))
			grip_factor = lerpf(1.0, 0.88, clampf(wetness, 0.0, 1.0))
	var curve_target_speed := lerpf(70.0,34.0,clampf(turn/0.62,0,1)) * grip_factor
	var passing_speed_limit := minf(66.0, braking_speed_limit * grip_factor)
	target_speed = minf(curve_target_speed, passing_speed_limit)
	if track.get_script().resource_path.ends_with("volcano_track.gd") and bool(track.call("is_jump_approach", nearest)):
		# Enter the volcanic ramp straight and fast, with the racing line centered.
		target_speed = maxf(target_speed, float(track.call("jump_target_speed")))
		lane_offset = move_toward(lane_offset, 0.0, delta * 8.0)
	if saturn_track: target_speed = minf(target_speed, 28.0)
	var following := false
	var desired_lane := passing_side * 3.0 if saturn_track else 0.0
	var rival := {} if turn > 0.52 else _rival_ahead()
	if not rival.is_empty():
		var gap: float = rival.gap
		var preferred_side := -passing_side if saturn_track else passing_side
		# Prefer the free side; if it is occupied, try the opposite lane before
		# braking. This makes the field split and pass instead of forming a train.
		if not _passing_lane_clear(preferred_side):
			preferred_side *= -1.0
		var lane_clear := _passing_lane_clear(preferred_side)
		# There is less usable road near a bend. Keep a generous wall margin while
		# still committing to an inside/outside move early on the straight.
		var lane_limit := lerpf(3.45, 2.15,clampf(turn/0.62,0,1))
		desired_lane = preferred_side * lane_limit if not saturn_track or lane_clear else passing_side * 3.0
		if lane_clear:
			# Commit to the move and use the acceleration advantage to complete it.
			var straight_bonus := 8.0 * (1.0-clampf(turn / 0.56, 0.0, 1.0))
			target_speed = minf(28.0 if saturn_track else passing_speed_limit, target_speed + straight_bonus)
		else:
			following = true
			# Do not brake just because a car is visible. Yield only when the
			# available stopping distance is genuinely short.
			target_speed = minf(target_speed,maxf(14.0,(gap-1.6)*3.2))
			var rival_car: RacingCar = rival.car
			var closing_speed := maxf(0.0,speed-rival_car.linear_velocity.length())
			if gap < 3.8 or (gap < 7.0 and closing_speed > 7.0):
				target_speed = minf(target_speed,maxf(3.0,(gap-1.4)*1.8))
	# Preserve the volcanic jump's minimum approach speed after passing logic.
	if track.get_script().resource_path.ends_with("volcano_track.gd") and bool(track.call("is_jump_approach", nearest)):
		target_speed = maxf(target_speed, float(track.call("jump_target_speed")))
		desired_lane = 0.0
	if saturn_track:
		target_speed = minf(target_speed, 28.0)
	# Fade back to the racing line after the pass; never snap the steering target
	# sideways, which was the main cause of AI cars meeting the barriers.
	lane_offset = move_toward(lane_offset,desired_lane,delta*6.5)
	var road_pose: Transform3D = track.call("road_transform",target_index)
	target += road_pose.basis.x * lane_offset
	planned_target = target
	planned_following = following
	_apply_controls(delta)
	_update_recovery(delta)

func _apply_controls(delta: float) -> void:
	var speed := car.linear_velocity.length()
	var local := car.global_basis.inverse() * (planned_target-car.global_position)
	var error := atan2(-local.x,-local.z)
	var commanded_speed := target_speed * clampf(1.0-absf(error)*0.24,0.82,1.0)
	# Smooth steering at every physics tick. The target is planned less often,
	# but the wheel no longer jumps from one discrete angle to another.
	car.driver.steering = move_toward(car.driver.steering,clampf(error*2.25,-1,1),delta*2.65)
	car.driver.throttle = clampf((commanded_speed-speed)*0.32,0,1.0)
	var desired_brake := clampf((speed-commanded_speed-1.0)*0.30,0,1)
	car.driver.brake = move_toward(car.driver.brake, desired_brake, delta * 2.5)
	if planned_following and commanded_speed<3.5:
		car.driver.throttle = 0.0
		car.driver.brake = 1.0

func _update_recovery(delta: float) -> void:
	if track.get_script().resource_path.ends_with("volcano_track.gd"):
		var speed := car.linear_velocity.length()
		blocked_time = blocked_time + delta if speed < 1.2 else 0.0
		off_track_time = off_track_time + delta if not track.is_on_circuit(car.global_position) else 0.0
		if car.global_position.y < track.points[nearest].y - 12.0 or off_track_time > 1.5 or blocked_time > 3.5:
			_begin_volcano_recovery()
		return
	var speed := car.linear_velocity.length()
	blocked_time = blocked_time+delta if speed<1.2 else 0.0
	off_track_time = off_track_time+delta if not track.is_on_circuit(car.global_position) else 0.0
	if blocked_time>3.5 or off_track_time>1.5 or car.global_position.y < track.points[nearest].y - 12.0:
		recover()

func _begin_volcano_recovery() -> void:
	if car.control_locked: return
	var jump_zone := bool(track.call("is_jump_zone", car.global_position))
	var index: int = int(track.call("recovery_index", car.global_position)) if jump_zone else _index_at_distance(route_distances[last_safe_index] - 5.0)
	var pose: Transform3D = track.road_transform(index)
	for offset in range(0, track.points.size(), 3):
		var candidate := posmod(index + offset, track.points.size())
		var candidate_pose: Transform3D = track.road_transform(candidate)
		var occupied := false
		for rival: RacingCar in rivals:
			if is_instance_valid(rival) and rival != car and candidate_pose.origin.distance_to(rival.global_position) < 9.0:
				occupied = true; break
		if not occupied:
			pose = candidate_pose; index = candidate; break
	car.freeze = true
	car.reset_to(pose)
	car.linear_velocity = Vector3.ZERO; car.angular_velocity = Vector3.ZERO
	car.control_locked = true
	var timer := get_tree().create_timer(2.0, true, false, true)
	timer.timeout.connect(func():
		if is_instance_valid(car):
			car.linear_velocity = Vector3.ZERO; car.angular_velocity = Vector3.ZERO
			car.control_locked = false; car.freeze = false
	)
	nearest = index; has_nearest = true; last_safe_index = index
	last_position = pose.origin; blocked_time = 0.0; off_track_time = 0.0; recovery_count += 1

func _rival_ahead() -> Dictionary:
	var closest: RacingCar
	var closest_gap := INF
	for rival: RacingCar in rivals:
		if not is_instance_valid(rival) or rival == car:
			continue
		var local := car.global_basis.inverse() * (rival.global_position - car.global_position)
		var gap := -local.z
		if gap > 0.0 and gap < 20.0 and absf(local.x) < (2.8 if saturn_track else 6.0) and gap < closest_gap:
			closest = rival
			closest_gap = gap
	if is_instance_valid(closest):
		return {"car": closest, "gap": closest_gap}
	return {}

func _passing_lane_clear(side: float) -> bool:
	for rival: RacingCar in rivals:
		if not is_instance_valid(rival) or rival == car:
			continue
		var local := car.global_basis.inverse() * (rival.global_position - car.global_position)
		# Keep the destination lane clear both ahead and just behind the car.
		if absf(local.x - side * 3.45) < 2.65 and absf(local.z) < 12.0:
			return false
	return true

func recover() -> bool:
	for step: int in range(0,track.points.size(),3):
		var index := (nearest+step)%track.points.size()
		var point := track.points[index]+Vector3.UP*0.82
		var occupied := false
		for rival in rivals:
			if is_instance_valid(rival) and rival != car and point.distance_to(rival.global_position) < 9.0:
				occupied = true
				break
		if occupied: continue
		var tangent := (track.points[(index+1)%track.points.size()]-track.points[index]).normalized()
		car.reset_to(Transform3D(Basis.looking_at(tangent),point))
		last_position = point
		blocked_time = 0
		off_track_time = 0
		recovery_count += 1
		return true
	return false

func _checkpoint(vehicle: RacingCar, index: int, forward: bool) -> void:
	if vehicle!=car:
		return
	if not forward:
		expected_checkpoint = 0
		lap_running = false
		return
	if index!=expected_checkpoint:
		expected_checkpoint = 0
		lap_running = false
		if index!=0:
			return
	if index==0:
		if lap_running:
			completed_circuits += 1
		lap_running = true
	expected_checkpoint = (index+1)%5

func _build_checkpoint_offsets() -> void:
	checkpoint_offsets.resize(5)
	var generated := track.get_node_or_null("Generated")
	var start_gate: Node3D
	if generated:
		for gate in generated.get_children():
			if gate is Area3D and int(gate.get_meta("index", -1)) == 0:
				start_gate = gate
				break
	if not start_gate:
		for i in range(5): checkpoint_offsets[i] = int(round(float(i) * track.points.size() / 5.0))
		return
	var start := track.nearest_index(start_gate.global_position)
	checkpoint_route_start = start
	for gate in generated.get_children():
		if gate is Area3D and gate.has_meta("index"):
			checkpoint_offsets[int(gate.get_meta("index"))] = posmod(track.nearest_index(gate.global_position)-start, track.points.size())

func _nearest_in_checkpoint_sector() -> int:
	if checkpoint_offsets.size() != 5: return track.nearest_index(car.global_position)
	var from_offset := checkpoint_offsets[posmod(expected_checkpoint-1, 5)]
	var to_offset := checkpoint_offsets[expected_checkpoint]
	if to_offset < from_offset: to_offset += track.points.size()
	var best := INF
	var result := nearest
	for offset in range(from_offset, to_offset+1):
		var candidate := posmod(checkpoint_route_start+offset, track.points.size())
		var distance := car.global_position.distance_squared_to(track.points[candidate])
		if distance < best: best = distance; result = candidate
	return result

func _build_route_distances() -> void:
	route_distances.resize(track.points.size())
	var distance := 0.0
	for i in range(track.points.size()):
		route_distances[i] = distance
		distance += track.points[i].distance_to(track.points[(i+1)%track.points.size()])

func _index_at_distance(distance: float) -> int:
	if route_distances.is_empty(): return 0
	var total := route_distances[route_distances.size()-1] + track.points[track.points.size()-1].distance_to(track.points[0])
	var target := fposmod(distance, total)
	var low := 0
	var high := route_distances.size()-1
	while low < high:
		var middle := (low+high+1)/2
		if route_distances[middle] <= target: low = middle
		else: high = middle-1
	return low

func _point_at_distance(distance: float) -> Vector3:
	var index := _index_at_distance(distance)
	var next := (index + 1) % track.points.size()
	var segment_length := route_distances[index+1]-route_distances[index] if index+1 < route_distances.size() else route_distances[0]+track.points[index].distance_to(track.points[0])-route_distances[index]
	var fraction := clampf((fposmod(distance, route_distances[route_distances.size()-1]+track.points[track.points.size()-1].distance_to(track.points[0]))-route_distances[index])/maxf(segment_length,0.001),0.0,1.0)
	return track.points[index].lerp(track.points[next],fraction)
