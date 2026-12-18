extends Node3D

# The remote car is an interpolated visual/kinematic proxy. It does not claim
# to perform authoritative collision or race validation on the server.
var pilot_name := "PILOTO"
var palette := Color("226ad4")
var appearance: Dictionary = {}
var vehicle: RacingCar
var target_position := Vector3.ZERO
var target_rotation := Quaternion.IDENTITY
var initialized := false
var last_sequence := -1
var target_velocity := Vector3.ZERO
var samples: Array[Dictionary] = []
var ghost_mode := true
var host_driven := false
var geometry_length_scale := 1.0
var race_epoch := ""
var remote_reset_epoch := -1
var wait_engine: AudioStreamPlayer3D
var wait_engine_enabled := true
var bot_proxy_idle := false
const INTERPOLATION_DELAY := 0.12
const MAX_EXTRAPOLATION := 0.18

func _ready() -> void:
	vehicle=preload("res://scenes/f1_car.tscn").instantiate() as RacingCar
	vehicle.geometry_length_scale = geometry_length_scale
	vehicle.build_default_visuals=false; vehicle.freeze=true; vehicle.freeze_mode=RigidBody3D.FREEZE_MODE_KINEMATIC
	add_child(vehicle); vehicle.collision_layer=2; vehicle.collision_mask=1 if ghost_mode else 3; vehicle.car_contacts_enabled = not ghost_mode
	vehicle.driver.automated=true
	var identity := (preload("res://resources/p16lego_identity.tres").duplicate(true) as PrototypeIdentity)
	identity.primary=palette; identity.prototype_name=pilot_name
	if not appearance.is_empty():
		identity.primary=Color.from_string(str(appearance.get("primary", "")), palette)
		identity.accent=Color.from_string(str(appearance.get("accent", "")), identity.accent)
		identity.pilot_suit=Color.from_string(str(appearance.get("suit", "")), identity.pilot_suit)
		identity.pilot_helmet=Color.from_string(str(appearance.get("helmet", "")), identity.pilot_helmet)
		identity.garage_tire_color=Color.from_string(str(appearance.get("tire", "")), identity.garage_tire_color)
		identity.garage_gradient_end=Color.from_string(str(appearance.get("gradient_end", "")), identity.garage_gradient_end)
		identity.garage_icon_data = str(appearance.get("icon", "")); identity.garage_roof_accessory = clampi(int(appearance.get("roof", 0)), 0, 3); identity.garage_fire = bool(appearance.get("fire", false))
	var assembly := PrototypeAssembly.new(); assembly.car=vehicle; assembly.identity=identity; vehicle.add_child(assembly)
	var cockpit := assembly.model.get_node_or_null("HumanCockpit")
	if cockpit: cockpit.visible=false
	var label := Label3D.new(); label.text=pilot_name; label.billboard=BaseMaterial3D.BILLBOARD_ENABLED; label.position=Vector3(0,2.5,0); label.pixel_size=.007; label.font_size=40; label.outline_size=8; label.modulate=Color.WHITE; vehicle.add_child(label)
	if name.begins_with("OnlineBot_"):
		assembly.configure_online_bot_visuals()
		set_bot_proxy_active(false)

func _ensure_wait_engine() -> void:
	if is_instance_valid(wait_engine): return
	wait_engine = AudioStreamPlayer3D.new(); wait_engine.name = "GridWaitEngine"; wait_engine.stream = preload("res://assets/audio/engine_loop.wav").duplicate() as AudioStreamWAV
	var engine_loop := wait_engine.stream as AudioStreamWAV; engine_loop.loop_mode = AudioStreamWAV.LOOP_FORWARD; engine_loop.loop_begin = 0; engine_loop.loop_end = int(round(engine_loop.get_length() * engine_loop.mix_rate))
	wait_engine.volume_db = -80.0; wait_engine.max_distance = 70.0; wait_engine.unit_size = 8.0; wait_engine.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE; vehicle.add_child(wait_engine)

func set_bot_proxy_active(active: bool) -> void:
	bot_proxy_idle = not active
	set_physics_process(active and not host_driven)
	if not is_instance_valid(vehicle): return
	vehicle.set_physics_process(active)
	if is_instance_valid(vehicle.driver): vehicle.driver.set_physics_process(false)

func apply_pose(data: Dictionary) -> void:
	var incoming_sequence := int(data.get("seq", -1))
	var epoch := str(data.get("epoch", ""))
	if not race_epoch.is_empty() and epoch != race_epoch:
		samples.clear(); last_sequence = -1; initialized = false
		vehicle.global_position = Vector3.ZERO; vehicle.reset_physics_interpolation()
	elif incoming_sequence <= last_sequence:
		return
	race_epoch = epoch
	var reset_marker := int(data.get("reset_epoch", 0))
	if remote_reset_epoch >= 0 and reset_marker != remote_reset_epoch:
		samples.clear(); initialized = false
	remote_reset_epoch = reset_marker
	var seq := incoming_sequence
	var p: Variant = data.get("position", []); var r: Variant = data.get("rotation", []); var v: Variant = data.get("velocity", [])
	if seq <= last_sequence or not p is Array or p.size() != 3 or not r is Array or r.size() != 4: return
	var now := Time.get_ticks_msec() / 1000.0
	var sample_position := Vector3(float(p[0]), float(p[1]), float(p[2]))
	var sample_rotation := Quaternion(float(r[0]), float(r[1]), float(r[2]), float(r[3])).normalized()
	var velocity := Vector3.ZERO
	if v is Array and v.size() == 3: velocity = Vector3(float(v[0]), float(v[1]), float(v[2]))
	samples.append({"time": now, "position": sample_position, "rotation": sample_rotation, "velocity": velocity})
	while samples.size() > 12: samples.pop_front()
	last_sequence = seq; target_position = sample_position; target_rotation = sample_rotation; target_velocity = velocity
	if not initialized:
		vehicle.global_position = sample_position; vehicle.global_basis = Basis(sample_rotation); vehicle.reset_physics_interpolation(); initialized = true

func set_wait_rev(value: float) -> void:
	if not is_instance_valid(vehicle): return
	var rev := clampf(value, 0.0, 1.0)
	vehicle.start_rev_enabled = rev > 0.01
	if is_instance_valid(vehicle.driver): vehicle.driver.throttle = rev
	if not wait_engine_enabled: return
	if rev <= 0.01:
		if is_instance_valid(wait_engine): wait_engine.stop(); wait_engine.volume_db = -80.0
		return
	_ensure_wait_engine()
	if not wait_engine.playing: wait_engine.play()
	wait_engine.volume_db = lerpf(wait_engine.volume_db, -26.0 + rev * 12.0, 0.35)
	wait_engine.pitch_scale = 0.65 + rev * 1.7

func reset_to_grid(pose: Transform3D) -> void:
	if not is_instance_valid(vehicle): return
	vehicle.freeze = true; vehicle.start_rev_enabled = false; vehicle.global_transform = pose; vehicle.reset_physics_interpolation()
	if is_instance_valid(wait_engine): wait_engine.stop(); wait_engine.volume_db = -80.0
	target_position = pose.origin; target_rotation = pose.basis.get_rotation_quaternion(); target_velocity = Vector3.ZERO
	samples.clear(); initialized = false; last_sequence = -1; race_epoch = ""
func _physics_process(delta: float) -> void:
	if host_driven or bot_proxy_idle: return
	if not initialized or samples.is_empty(): return
	var now := Time.get_ticks_msec() / 1000.0
	var render_time := now - INTERPOLATION_DELAY
	var render_position: Vector3 = samples[0]["position"]
	var render_rotation: Quaternion = samples[0]["rotation"]
	var render_velocity: Vector3 = samples[0]["velocity"]
	var found := false
	for i in range(1, samples.size()):
		var a: Dictionary = samples[i - 1]; var b: Dictionary = samples[i]
		if render_time <= float(b["time"]):
			var duration := maxf(0.001, float(b["time"]) - float(a["time"]))
			var t := clampf((render_time - float(a["time"])) / duration, 0.0, 1.0)
			render_position = (a["position"] as Vector3).lerp(b["position"], t); render_rotation = (a["rotation"] as Quaternion).slerp(b["rotation"], t); render_velocity = (a["velocity"] as Vector3).lerp(b["velocity"], t); found = true; break
	if not found:
		var latest: Dictionary = samples[samples.size() - 1]
		var sample_age := maxf(0.0, render_time - float(latest["time"]))
		var extrapolation := minf(sample_age, MAX_EXTRAPOLATION)
		render_position = latest["position"] + latest["velocity"] * extrapolation; render_rotation = latest["rotation"]; render_velocity = latest["velocity"]
		if sample_age > MAX_EXTRAPOLATION: render_velocity = Vector3.ZERO
	var error := vehicle.global_position.distance_to(render_position)
	if error > 60.0:
		vehicle.global_position = render_position; vehicle.reset_physics_interpolation()
	else:
		vehicle.global_position = render_position
	vehicle.global_basis = Basis(vehicle.global_basis.get_rotation_quaternion().slerp(render_rotation, 1.0 - exp(-delta * 14.0)))
	vehicle.linear_velocity = render_velocity
