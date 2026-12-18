class_name RacingCameras
extends Node3D

var car: RacingCar
var chase: Camera3D
var cockpit: Camera3D
var distant: Camera3D
var view_index: int = 1
var view_count: int = 3
var camera_action: String = "camera"
var distant_initialized: bool = false
var cockpit_active: bool = false
var arcade_speed_enabled:=false
var arcade_chase_fov_delta:=0.0
var arcade_cockpit_fov_delta:=0.0
var arcade_distant_fov_delta:=0.0
var cockpit_base_fov:=76.0
var initialized: bool = false
var previous_car_position: Vector3 = Vector3.ZERO
var cockpit_motion: Vector3 = Vector3.ZERO
var vibration_time: float = 0.0
var motion_enabled: bool = true
var cockpit_roll: float = 0.0
var eye_position: Vector3 = Vector3(0,0.72,-0.25)
var look_angles := Vector2.ZERO
var mouse_look := Vector2.ZERO
var mouse_looking := false
var previous_mouse_mode := Input.MOUSE_MODE_VISIBLE
var previous_look_back := false
const LOOK_LIMIT := Vector2(PI, 0.65)

func end_mouse_look() -> void:
	if mouse_looking:
		Input.mouse_mode = previous_mouse_mode
	mouse_looking = false
	mouse_look = Vector2.ZERO

func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		end_mouse_look()
		look_angles = Vector2.ZERO

func _exit_tree() -> void:
	end_mouse_look()

func _input(event: InputEvent) -> void:
	# A shared mouse and the first controller belong only to player 1.
	if camera_action != "camera" or get_tree().paused:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT:
		if event.pressed:
			previous_mouse_mode = Input.mouse_mode
			mouse_looking = true
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		else:
			end_mouse_look()
	elif event is InputEventMouseMotion and mouse_looking:
		mouse_look += -event.relative * 0.006
		mouse_look = mouse_look.clamp(-LOOK_LIMIT, LOOK_LIMIT)

func update_look(delta: float) -> void:
	var target := mouse_look
	if camera_action == "camera":
		var stick := Input.get_vector("look_left", "look_right", "look_up", "look_down", 0.20)
		target += -stick * LOOK_LIMIT
		if Input.is_action_pressed("look_center"):
			mouse_look = Vector2.ZERO
			target = Vector2.ZERO
	look_angles = look_angles.lerp(target.clamp(-LOOK_LIMIT, LOOK_LIMIT), 1.0 - exp(-12.0 * delta))
@export var chase_offset: Vector3 = Vector3(0,1.65,4.65)
@export var chase_target: Vector3 = Vector3(0,-0.02,-0.60)
@export var chase_base_fov: float = 49.0

func _ready() -> void:
	chase = Camera3D.new()
	# Chase uses the car's interpolated pose and its own render-frame smoothing.
	chase.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	chase.fov = chase_base_fov
	chase.far = 700
	add_child(chase)
	distant = Camera3D.new()
	distant.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	distant.fov = 50
	distant.far = 700
	add_child(distant)
	cockpit = Camera3D.new()
	cockpit.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cockpit.fov = 83
	cockpit.near = 0.05
	car.add_child(cockpit)
	cockpit.top_level = true
	cockpit.position = Vector3(0, 0.72, -0.25)
	car.repositioned.connect(reset_feedback)
	chase.make_current()

func reset_feedback() -> void:
	end_mouse_look()
	look_angles = Vector2.ZERO
	cockpit_motion = Vector3.ZERO
	cockpit_roll = 0.0
	arcade_chase_fov_delta=0
	arcade_cockpit_fov_delta=0
	arcade_distant_fov_delta=0
	initialized = false
	distant_initialized = false

func set_view(index: int) -> void:
	end_mouse_look()
	look_angles = Vector2.ZERO
	view_index = posmod(index,view_count)
	cockpit_active = view_index==0
	[cockpit,chase,distant][view_index].make_current()

func use_viewport(viewport: SubViewport) -> void:
	for camera: Camera3D in [cockpit,chase,distant]:
		camera.reparent(viewport,false)
	set_view(view_index)

func _process(delta: float) -> void:
	update_look(delta)
	if Input.is_action_just_pressed("camera_motion"):
		motion_enabled = not motion_enabled
	if cockpit_active and view_index!=0:
		set_view(0)
	elif not cockpit_active and view_index==0:
		set_view(1)
	if Input.is_action_just_pressed(camera_action):
		set_view(view_index+1)
	var pose := car.get_global_transform_interpolated()
	var looking_back := Input.is_action_pressed("p2_look_back" if camera_action == "p2_camera" else "look_back")
	if looking_back != previous_look_back:
		# Switch sides immediately instead of slowly orbiting through the car.
		initialized = false
		distant_initialized = false
		previous_look_back = looking_back
	var speed := car.linear_velocity.length()
	vibration_time += delta
	var motion := Vector3.ZERO
	if motion_enabled:
		motion = Vector3(-car.local_acceleration.x * 0.0012, -car.local_acceleration.y * 0.0005, -car.local_acceleration.z * 0.0013)
		var engine_vibe:=smoothstep(.16,.92,car.engine_revs())*smoothstep(.08,.68,maxf(car.engine_load,car.delivered_throttle))
		motion.x += sin(vibration_time*(51.0+car.engine_revs()*35.0))*engine_vibe*.0022
		motion.y += sin(vibration_time*(69.0+car.engine_revs()*41.0))*engine_vibe*.0030
		var roughness := car.surface_roughness * minf(speed / 15.0, 1.0) if car.grounded_wheels > 0 else 0.0
		if bool(car.get_meta("volcanic_rock_vibration", false)):
			roughness = maxf(roughness, 0.28)
		motion.y += sin(vibration_time * 63.0) * roughness * 0.006
		motion.x += sin(vibration_time * 47.0) * roughness * 0.003
		# Head movement stays inside the cockpit's safe eye clearance.
		motion = motion.clamp(Vector3(-0.020,-0.012,-0.018),Vector3(0.020,0.012,0.018))
	cockpit_motion = cockpit_motion.lerp(motion, 1.0 - exp(-9.0 * delta))
	cockpit_roll = lerpf(cockpit_roll, clampf(car.local_acceleration.x * 0.0007, -0.018, 0.018) if motion_enabled else 0.0, 1.0 - exp(-5.0 * delta))
	cockpit.global_transform = pose * Transform3D(Basis.from_euler(Vector3(look_angles.y, PI if looking_back else look_angles.x, cockpit_roll)), eye_position + cockpit_motion)
	# Close rear framing: keep the rear tires large and the horizon readable.
	var target := pose * chase_target
	var widening: float=arcade_chase_fov_delta if arcade_speed_enabled else clampf(speed/55.5556,0,1)*3.5
	chase.fov = lerpf(chase.fov,chase_base_fov+widening,1-exp(-3*delta))
	if arcade_speed_enabled: cockpit.fov=lerpf(cockpit.fov,cockpit_base_fov+arcade_cockpit_fov_delta,1-exp(-3*delta))
	if arcade_speed_enabled: distant.fov=lerpf(distant.fov,50.0+arcade_distant_fov_delta,1-exp(-3*delta))
	# Same look direction in every view: looking up lowers the orbit camera.
	var orbit := Basis.from_euler(Vector3(look_angles.y, PI if looking_back else look_angles.x, 0))
	var desired := pose * (chase_target + orbit * (chase_offset - chase_target))
	desired.y = maxf(desired.y, pose.origin.y + 0.35)
	# Follow translation immediately; smooth rotation without stretching the gap
	# behind an accelerating car. Reset still snaps safely to the new position.
	if initialized:
		chase.global_position += pose.origin-previous_car_position
	if distant_initialized:
		distant.global_position += pose.origin-previous_car_position
	previous_car_position = pose.origin
	var query := PhysicsRayQueryParameters3D.create(target, desired, 1, [car.get_rid()])
	var hit := car.get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		desired = hit.position + hit.normal * 0.35
	if not initialized or chase.global_position.distance_to(desired) > 25:
		chase.global_position = desired
		initialized = true
	else:
		chase.global_position = chase.global_position.lerp(desired, 1.0 - exp(-7.0 * delta))
	var view_target := pose * (chase_target + Vector3(0, 0, 2.0)) if looking_back else target
	chase.look_at(view_target)
	var distant_desired := pose * (chase_target + orbit * (Vector3(0,3,8.5) - chase_target))
	distant_desired.y = maxf(distant_desired.y, pose.origin.y + 0.35)
	var distant_query := PhysicsRayQueryParameters3D.create(target,distant_desired,1,[car.get_rid()])
	var distant_hit := car.get_world_3d().direct_space_state.intersect_ray(distant_query)
	if not distant_hit.is_empty():
		distant_desired = distant_hit.position+distant_hit.normal*0.35
	if not distant_initialized or distant.global_position.distance_to(distant_desired)>25:
		distant.global_position = distant_desired
		distant_initialized = true
	else:
		distant.global_position = distant.global_position.lerp(distant_desired,1-exp(-7*delta))
	distant.look_at(view_target)
