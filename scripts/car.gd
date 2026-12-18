class_name RacingCar
extends RigidBody3D

signal part_detached(part_id: String)
signal repositioned
signal impact(strength: float)
const BODY_BOX_SIZE := Vector3(2.28, 0.58, 4.05)
signal vehicle_broken
signal durability_changed(current: int, maximum: int)
signal gear_changed(previous: int, current: int)

@export var config: VehicleConfig = preload("res://resources/f1.tres")
var driver: DriverInput
var geometry_length_scale: float = 1.0
var steer: float = 0.0
var parts: Array[VehiclePart] = []
var wheels: Array[Node3D] = []
var wheel_rotors: Array[Node3D] = []
var debris: Array[RigidBody3D] = []
var wheel_positions: Array[Vector3] = [Vector3(-0.87, 0.12, -1.45), Vector3(0.87, 0.12, -1.45), Vector3(-0.87, 0.12, 1.35), Vector3(0.87, 0.12, 1.35)]
var collision_box_size := BODY_BOX_SIZE
var upright_assist := false
var upright_strength := 900.0
var mass_override := -1.0
var reset_requested: bool = false
var reset_epoch := 0
var car_contacts_enabled := true
var reset_transform: Transform3D
var gear: int = 1
var reversing: bool = false
var direction_wait: float = 0.0
var local_acceleration: Vector3 = Vector3.ZERO
var tire_slip: float = 0.0
var surface_roughness: float = 0.0
var grounded_wheels: int = 0
var wheel_contacts: Array[Dictionary] = [{}, {}, {}, {}]
var previous_velocity: Vector3 = Vector3.ZERO
var impact_cooldown: float = 0.0
const MAX_DURABILITY := 4
var durability := MAX_DURABILITY
var damage_cooldown := 0.0
var broken := false
var engine_rpm: float = 3500.0
var engine_load: float = 0.0
var shift_cooldown: float = 0.0
var delivered_throttle: float = 0.0
var stability_torque: float = 0.0
var start_rev_enabled := false
var control_locked := false
@export var build_default_visuals: bool = true

func engine_revs() -> float:
	return clampf((engine_rpm - config.idle_rpm) /(config.redline_rpm - config.idle_rpm), 0.0, 1.0)

func _update_engine(speed: float, pedal: float, delta: float) -> void:
	shift_cooldown = maxf(0.0, shift_cooldown - delta)
	var previous := gear
	gear = -1 if reversing else maxi(gear, 1)
	var wheel_rpm := absf(speed) * 60.0 /(TAU * config.wheel_radius)
	if not reversing and shift_cooldown <= 0.0:
		var coupled := wheel_rpm * config.final_drive * config.gear_ratios[gear - 1]
		if coupled > config.shift_up_rpm and gear < config.gear_ratios.size():
			gear += 1
		elif coupled < config.shift_down_rpm and gear > 1:
			var lower := wheel_rpm * config.final_drive * config.gear_ratios[gear - 2]
			if lower < config.shift_up_rpm: gear -= 1
	if gear != previous:
		shift_cooldown = config.shift_interval
		gear_changed.emit(previous, gear)
	var ratio := config.gear_ratios[0]if reversing else config.gear_ratios[gear - 1]
	var coupled_rpm := wheel_rpm * ratio * config.final_drive
	var clutch := smoothstep(0.0, 6.0, absf(speed))
	var free_rpm := config.idle_rpm + pedal * 4000.0
	var target := clampf(lerpf(free_rpm, maxf(config.idle_rpm, coupled_rpm), clutch), config.idle_rpm, config.redline_rpm)
	engine_rpm = lerpf(engine_rpm, target, 1.0 - exp(- config.rpm_response * delta))


	var load_response := 18.0 if pedal > engine_load else 14.0
	engine_load = lerpf(engine_load, pedal, 1.0 - exp(- load_response * delta))

func _physics_process(delta: float) -> void:


	if freeze and start_rev_enabled and driver:
		delivered_throttle = move_toward(delivered_throttle, driver.throttle, config.throttle_response * delta)
		_update_engine(0.0, delivered_throttle, delta)
	if driver and(driver.throttle > 0.05 or driver.brake > 0.05):
		sleeping = false

func _update_drive_direction(speed: float, delta: float) -> void:
	var wants_reverse := driver.brake > 0.1 and driver.throttle < 0.05
	var wants_forward := driver.throttle > 0.1 and driver.brake < 0.05
	var wants_change := wants_forward if reversing else wants_reverse
	if wants_change and absf(speed) < 0.4:
		direction_wait += delta
		if direction_wait >= config.direction_change_delay:
			reversing = not reversing
			direction_wait = 0.0
	else:
		direction_wait = 0.0

func _ready() -> void:
	car_contacts_enabled = not GameSelection.ghost_enabled
	add_to_group("racing_cars")
	call_deferred("_configure_car_exceptions")
	for i in range(wheel_positions.size()):
		wheel_positions[i].z *= geometry_length_scale
	mass = mass_override if mass_override > 0.0 else config.mass_kg
	engine_rpm = config.idle_rpm
	collision_layer = 2
	collision_mask = 3
	continuous_cd = true
	contact_monitor = true
	max_contacts_reported = 12
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0, -0.12, 0)
	angular_damp = 0.45
	linear_damp = 0.0
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()



	shape.size = collision_box_size * Vector3(1.0, 1.0, geometry_length_scale)
	collision.shape = shape
	add_child(collision)
	driver = DriverInput.new()
	add_child(driver)
	_build_visuals()

func _build_visuals() -> void:
	var red := Color("e83b32")
	var navy := Color("14283c")
	_add_part("chassis", Vector3(1.15, 0.38, 2.5), Vector3(0, 0.02, 0.3), red)
	_add_part("nose", Vector3(0.42, 0.28, 1.5), Vector3(0, 0.02, -1.45), red)
	_add_part("left_sidepod", Vector3(0.38, 0.48, 1.6), Vector3(-0.69, 0.07, 0.5), navy)
	_add_part("right_sidepod", Vector3(0.38, 0.48, 1.6), Vector3(0.69, 0.07, 0.5), navy)
	_add_part("engine_cover", Vector3(0.55, 0.6, 1.1), Vector3(0, 0.35, 1.0), red)
	_add_part("front_wing", Vector3(2.0, 0.12, 0.52), Vector3(0, -0.12, -2.1), navy, true, config.front_downforce)
	_add_part("rear_wing", Vector3(1.9, 0.15, 0.5), Vector3(0, 0.7, 1.85), navy, true, config.rear_downforce)
	if not build_default_visuals:
		for at: Vector3 in wheel_positions:
			var pivot := Node3D.new()
			pivot.position = at - Vector3(0, 0.24, 0)
			add_child(pivot)
			var rotor := Node3D.new()
			pivot.add_child(rotor)
			wheels.append(pivot)
			wheel_rotors.append(rotor)
		return
	RacingGeometry.box(self, Vector3(0.8, 0.12, 0.78), Vector3(0, 0.25, -0.28), Color("101923"))
	for x: float in[-0.42, 0.42]:
		RacingGeometry.box(self, Vector3(0.09, 0.36, 0.85), Vector3(x, 0.39, -0.28), red)
		RacingGeometry.box(self, Vector3(0.08, 0.65, 0.12), Vector3(x, 0.4, 1.85), red)
	for at: Vector3 in wheel_positions:
		var pivot := Node3D.new()
		pivot.position = at - Vector3(0, 0.24, 0)
		add_child(pivot)
		var rotor := Node3D.new()
		pivot.add_child(rotor)
		wheel_rotors.append(rotor)
		var tire := MeshInstance3D.new()
		var cylinder := CylinderMesh.new()
		cylinder.top_radius = config.wheel_radius
		cylinder.bottom_radius = config.wheel_radius
		cylinder.height = 0.34
		cylinder.radial_segments = 16
		tire.mesh = cylinder
		tire.rotation.z = PI / 2.0
		tire.material_override = RacingGeometry.material(Color("15191e"))
		rotor.add_child(tire)
		for side: float in[-1.0, 1.0]:
			for spoke: int in range(5):
				var angle := TAU * float(spoke) / 5.0
				var rim := RacingGeometry.box(rotor, Vector3(0.025, 0.32, 0.055), Vector3(side * 0.178, cos(angle) * 0.11, sin(angle) * 0.11), Color("b5c7ce"))
				rim.rotation.x = angle
		wheels.append(pivot)
		var suspension := RacingGeometry.box(self, Vector3(0.7, 0.055, 0.08), Vector3(at.x * 0.55, -0.05, at.z), Color("677c89"))
		suspension.rotation.y = 0.15 if at.x > 0 else-0.15

	for z: float in[0.7, 1.05, 1.4]:
		for x: float in[-0.16, 0.16]:
			RacingGeometry.box(self, Vector3(0.13, 0.06, 0.13), Vector3(x, 0.68, z), red)

func _add_part(id: String, size: Vector3, at: Vector3, color: Color, can_break: bool = false, aero: float = 0.0) -> void:
	var part := VehiclePart.new()
	part.name = id
	part.part_id = id
	part.position = Vector3(at.x, at.y, at.z * geometry_length_scale)
	part.dimensions = Vector3(size.x, size.y, size.z * geometry_length_scale)
	part.detachable = can_break
	part.downforce = aero
	add_child(part)
	if build_default_visuals:
		RacingGeometry.box(part, size, Vector3.ZERO, color)
	parts.append(part)

func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	if reset_requested:
		state.transform = reset_transform
		state.linear_velocity = Vector3.ZERO
		state.angular_velocity = Vector3.ZERO
		reset_requested = false
		call_deferred("reset_physics_interpolation")
		return
	var basis := state.transform.basis
	var forward := - basis.z
	var up := basis.y
	var speed := state.linear_velocity.dot(forward)
	local_acceleration = basis.inverse() *((state.linear_velocity - previous_velocity) / state.step)
	local_acceleration = local_acceleration.limit_length(45.0)
	previous_velocity = state.linear_velocity
	tire_slip = 0.0
	surface_roughness = 0.0
	grounded_wheels = 0
	wheel_contacts = [{}, {}, {}, {}]
	impact_cooldown = maxf(0.0, impact_cooldown - state.step)
	damage_cooldown = maxf(0.0, damage_cooldown - state.step)
	_update_drive_direction(speed, state.step)
	var brake_input := driver.throttle if reversing else driver.brake
	var drive_input := driver.brake if reversing else driver.throttle

	if driver.throttle > 0.05 and driver.brake > 0.05:
		drive_input = 0.0
		brake_input = maxf(driver.throttle, driver.brake)
	delivered_throttle = move_toward(delivered_throttle, drive_input, config.throttle_response * state.step)
	var applied_throttle := delivered_throttle if brake_input <= 0.05 else 0.0
	_update_engine(speed, applied_throttle, state.step)
	var drive_limit := config.reverse_maximum_speed if reversing else config.maximum_speed
	var drive_force := config.reverse_force if reversing else config.engine_force
	var falloff := 1.0 if reversing else config.engine_falloff_exponent
	var motor_force := applied_throttle * drive_force * maxf(0.0, 1.0 - pow(absf(speed) / drive_limit, falloff))
	if str(get_meta("unfair_effect", "")) == "slow": motor_force *= 0.35
	if str(get_meta("unfair_effect", "")) == "lock": motor_force *= 0.12
	if reversing:
		motor_force = - motor_force
	var max_steer := config.steering_angle /(1.0 + absf(speed) / 30.0)


	var unfair_effect := str(get_meta("unfair_effect", ""))
	var steering_multiplier := 1.0
	if unfair_effect == "reverse": steering_multiplier = -1.0 if int(Time.get_ticks_msec() / 360.0) % 2 == 0 else 1.0
	var steering_target := driver.steering * max_steer * steering_multiplier
	if unfair_effect == "chicken":
		steering_target = clampf(steering_target * 0.65 + sin(Time.get_ticks_msec() * 0.012) * max_steer * 0.3, - max_steer, max_steer)
	var centering := absf(driver.steering) < 0.01 or steer * steering_target < 0.0
	var steering_speed := config.steering_rate * max_steer *(1.8 if centering else 1.0)
	steer = move_toward(steer, steering_target, steering_speed * state.step)
	var sand_wheels := 0
	for i: int in range(4):
		var visual_forward := forward.rotated(up, steer if i < 2 else 0.0)
		wheel_rotors[i].rotation.x = wrapf(wheel_rotors[i].rotation.x - state.linear_velocity.dot(visual_forward) * state.step / config.wheel_radius, - PI, PI)
		var anchor := state.transform * wheel_positions[i]
		var query := PhysicsRayQueryParameters3D.create(anchor, anchor - up *(config.suspension_rest + config.wheel_radius), 1, [get_rid()])
		var hit := state.get_space_state().intersect_ray(query)
		if hit.is_empty():
			continue
		var point: Vector3 = hit.position
		var normal: Vector3 = hit.normal
		var offset := point - state.transform.origin
		var velocity := state.linear_velocity + state.angular_velocity.cross(offset)
		var compression := config.suspension_rest -(anchor.distance_to(point) - config.wheel_radius)
		var load := clampf(compression * config.spring_rate - velocity.dot(up) * config.damping, 0.0, 18000.0)
		state.apply_force(up * load, offset)
		var wheel_forward := forward.rotated(up, steer if i < 2 else 0.0)
		wheel_forward = wheel_forward.slide(normal).normalized()
		var side := wheel_forward.cross(normal).normalized()
		var longitudinal := velocity.dot(wheel_forward)
		var lateral := velocity.dot(side)
		var surface: SurfaceConfig = hit.collider.get_meta("surface", preload("res://resources/asphalt.tres"))


		var skid := clampf((absf(lateral) - 0.75) / 4.0, 0.0, 1.0)
		if brake_input > 0.08:
			skid = maxf(skid, clampf((absf(longitudinal) - 4.0) / 17.0, 0.0, 1.0) * brake_input)
		var visual_sand: bool = bool(hit.collider.get_meta("sand_visual", false))
		if visual_sand: sand_wheels += 1
		wheel_contacts[i] = {"position": point, "loose": surface.resource_path.ends_with("runoff.tres") or visual_sand, "skid": skid, "surface_path": surface.resource_path}
		grounded_wheels += 1
		surface_roughness = maxf(surface_roughness, clampf((surface.rolling_resistance - 0.015) / 0.075, 0.0, 1.0))
		tire_slip = maxf(tire_slip, clampf((absf(lateral) - 0.6) / 5.0, 0.0, 1.0))
		var grip := load * config.tire_grip * surface.grip * surface.moisture_multiplier
		if i >= 2 and driver.handbrake > 0.05: grip *= lerpf(1.0, 0.4, driver.handbrake)
		if unfair_effect == "oil": grip *= 0.48
		var engine := motor_force / 2.0 if i >= 2 else 0.0
		var brake_share := config.front_brake_bias * 0.5 if i < 2 else(1.0 - config.front_brake_bias) * 0.5
		var wheel_brake_limit := config.brake_force * brake_share
		var braking := clampf(longitudinal * config.brake_response, - wheel_brake_limit, wheel_brake_limit) * brake_input
		if i >= 2 and driver.handbrake > 0.05:
			braking += clampf(longitudinal * config.brake_response, - wheel_brake_limit, wheel_brake_limit) * driver.handbrake
			wheel_contacts[i]["skid"] = maxf(skid, driver.handbrake * smoothstep(3.0, 12.0, absf(longitudinal)))
		var rolling := clampf(longitudinal * 100.0, - load * surface.rolling_resistance, load * surface.rolling_resistance)

		var lateral_force := clampf(- lateral * config.lateral_response, - grip, grip)
		var traction_budget := sqrt(maxf(0.0, grip * grip - lateral_force * lateral_force))
		engine = clampf(engine, - traction_budget * config.traction_fraction, traction_budget * config.traction_fraction)
		if drive_input < 0.01 and brake_input < 0.01 and state.linear_velocity.length() < config.parking_hold_speed:



			rolling = clampf(longitudinal * config.parking_response, - grip, grip)
			lateral_force = clampf(- lateral * config.parking_response, - grip, grip)
		var tire_force := Vector2(engine - braking - rolling, lateral_force).limit_length(grip)
		state.apply_force(wheel_forward * tire_force.x + side * tire_force.y, offset)
		wheels[i].position.y = wheel_positions[i].y -(anchor.distance_to(point) - config.wheel_radius)
		wheels[i].rotation.y = steer if i < 2 else 0.0

	if sand_wheels > 0:
		var horizontal_velocity := state.linear_velocity.slide(up)
		state.apply_central_force(- horizontal_velocity * mass * 0.7 * float(sand_wheels) / 4.0)
	stability_torque = 0.0
	if upright_assist:
		var bike_up := state.transform.basis.y.normalized()
		var correction := bike_up.cross(Vector3.UP) * upright_strength
		var angular_sideways := state.angular_velocity - Vector3.UP * state.angular_velocity.dot(Vector3.UP)
		state.apply_torque(correction - angular_sideways * 150.0)
	if grounded_wheels >= 3 and absf(speed) > 3.0:
		var slip_angle := atan2(state.linear_velocity.dot(basis.x), absf(speed))
		var requested_yaw := speed * tan(steer) /(wheel_positions[2].z - wheel_positions[0].z)
		var target_yaw := requested_yaw - slip_angle * config.stability_slip_gain
		var fade := smoothstep(3.0, 12.0, absf(speed))
		stability_torque = clampf((target_yaw - state.angular_velocity.dot(up)) * config.stability_yaw_gain, - config.stability_torque_limit, config.stability_torque_limit) * fade
		state.apply_torque(up * stability_torque)
	if unfair_effect == "slow" and state.linear_velocity.length() > 8.0:
		state.apply_central_force(- state.linear_velocity * mass * 0.7)
	state.apply_central_force(- state.linear_velocity * state.linear_velocity.length() * config.drag)
	for part: VehiclePart in parts:
		if part.attached and part.downforce > 0:
			state.apply_force(- up * part.downforce * speed * speed, basis * part.position)
	_check_impacts(state)

func _check_impacts(state: PhysicsDirectBodyState3D) -> void:
	var total_impulse := 0.0
	var eligible_impulse := 0.0
	for i in range(state.get_contact_count()):
		var normal := state.get_contact_local_normal(i)
		if absf(normal.y) > 0.65:
			continue
		var contact := state.transform.affine_inverse() * state.get_contact_local_position(i)
		var impulse := state.get_contact_impulse(i).length()
		total_impulse += impulse
		var other := state.get_contact_collider_object(i)


		if _collision_can_damage(other is RacingCar, contact.z): eligible_impulse += impulse
	var impact_strength := total_impulse / mass
	if impact_strength > 1.5 and impact_cooldown <= 0.0:
		impact_cooldown = 0.25
		call_deferred("emit_signal", "impact", clampf(impact_strength / 15.0, 0.0, 1.0))
	if eligible_impulse / mass > 2.0 and damage_cooldown <= 0.0 and not broken:
		damage_cooldown = 0.9
		call_deferred("_apply_collision_damage")

func _collision_can_damage(other_is_car: bool, local_z: float) -> bool:
	return not(other_is_car and local_z < -0.8)

func apply_synchronized_contact(delta_velocity: Vector3, strength: float, contact_z: float) -> void:
	apply_central_impulse(delta_velocity * mass)
	if strength > 0.1: impact.emit(strength)
	if delta_velocity.length() > 2.0 and damage_cooldown <= 0.0 and _collision_can_damage(true, contact_z):
		damage_cooldown = 0.9
		_apply_collision_damage()

func _apply_collision_damage() -> void:
	var selection := get_node_or_null("/root/GameSelection")
	if broken or(selection and not selection.explosion_enabled):
		return
	durability = maxi(0, durability - 1)
	durability_changed.emit(durability, MAX_DURABILITY)
	if durability == 0:
		broken = true
		if vehicle_broken.has_connections():
			vehicle_broken.emit()
		else:

			for part in parts:
				if part.detachable and part.attached: detach_part(part)
			freeze = true
			get_tree().create_timer(1.4).timeout.connect(_finish_ai_break)

func _finish_ai_break() -> void:
	if not is_inside_tree():
		return
	var pose := global_transform
	restore_durability()
	reset_to(pose)
	freeze = false

func restore_durability() -> void:
	broken = false;durability = MAX_DURABILITY;damage_cooldown = 1.0
	durability_changed.emit(durability, MAX_DURABILITY)

func detach_part(part: VehiclePart) -> void:
	var body := part.detach(self)
	if body == null:
		return
	debris.append(body)
	part_detached.emit(part.part_id)
	if debris.size() > 8:
		var oldest := debris.pop_front() as RigidBody3D
		if is_instance_valid(oldest):
			oldest.queue_free()
	get_tree().create_timer(30.0).timeout.connect(_expire_debris.bind(body.get_instance_id()))

func _expire_debris(instance_id: int) -> void:
	var body := instance_from_id(instance_id)
	if is_instance_valid(body):
		debris.erase(body)
		body.queue_free()

func reset_to(at: Transform3D) -> void:
	reset_epoch += 1
	wheel_contacts = [{}, {}, {}, {}]
	reset_transform = at
	reset_requested = true
	sleeping = false
	steer = 0
	reversing = false
	direction_wait = 0.0
	gear = 1
	engine_rpm = config.idle_rpm
	engine_load = 0.0
	shift_cooldown = 0.0
	delivered_throttle = 0.0
	stability_torque = 0.0
	previous_velocity = Vector3.ZERO
	local_acceleration = Vector3.ZERO
	tire_slip = 0.0
	surface_roughness = 0.0
	grounded_wheels = 0
	impact_cooldown = 0.0
	for rotor: Node3D in wheel_rotors:
		rotor.rotation = Vector3.ZERO
	driver.throttle = 0
	driver.brake = 0
	driver.handbrake = 0
	driver.steering = 0
	for part: VehiclePart in parts:
		part.restore()
	for body: RigidBody3D in debris:
		if is_instance_valid(body):
			body.queue_free()
	debris.clear()
	repositioned.emit()

func _configure_car_exceptions() -> void:
	for other in get_tree().get_nodes_in_group("racing_cars"):
		if other == self or not other is RacingCar: continue
		if not car_contacts_enabled or not other.car_contacts_enabled:
			add_collision_exception_with(other)
			other.add_collision_exception_with(self)
