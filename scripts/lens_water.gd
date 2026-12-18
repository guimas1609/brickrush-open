extends CanvasLayer

const CAPACITY := 16
var car: RacingCar
var other: RacingCar
var cameras: RacingCameras
var enabled := true
var cockpit_only := false
var cockpit_rate_scale := 1.0
var clear_on_view_change := false
var streaks_enabled := false
var wetness := 0.75
var spray_active := true
var accumulator := 0.0
var rng := RandomNumberGenerator.new()
var drops: Array[Dictionary] = []
var previous_camera_view := -1

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	layer = -1 # After the 3D world, before HUD; each split viewport owns its copy.
	rng.seed = 51827 + (1 if car.driver.action_prefix == "p2_" else 0)
	for i: int in range(CAPACITY):
		var rect := ColorRect.new()
		rect.name = "LensDrop%d" % i
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var material := ShaderMaterial.new()
		material.shader = preload("res://assets/shaders/lens_drop.gdshader")
		rect.material = material
		rect.visible = false
		add_child(rect)
		drops.append({"rect": rect, "uv": Vector2.ZERO, "radius": 0.0, "age": 0.0, "life": 0.0})
	car.repositioned.connect(clear_drops)

func protected_center(uv: Vector2) -> bool:
	return Rect2(0.28, 0.17, 0.44, 0.60).has_point(uv)

func rate() -> float:
	if not enabled or wetness <= 0 or (cockpit_only and not cameras.cockpit_active):
		return 0.0
	var speed := car.linear_velocity.length()
	var following := 0.0
	if spray_active and is_instance_valid(other):
		var offset := other.global_position - car.global_position
		var ahead := offset.dot(-car.global_basis.z)
		var lateral := absf(offset.dot(car.global_basis.x))
		if ahead > 3 and ahead < 24 and lateral < 3.5 and other.grounded_wheels >= 2:
			following = smoothstep(3.0, 18.0, other.linear_velocity.length()) * (1.0 - smoothstep(12.0, 24.0, ahead))
	return wetness * (0.7 + smoothstep(0, 35, speed) * 1.5 + following * 2.0) * (cockpit_rate_scale if cameras.cockpit_active else 0.65)

func spawn_drop() -> void:
	for drop: Dictionary in drops:
		if drop.life > 0:
			continue
		var uv := Vector2(rng.randf_range(0.035, 0.965), rng.randf_range(0.09, 0.93))
		# Keep the racing line and upper-left lab/HUD area clear, including radius.
		if protected_center(uv) or (uv.x < 0.46 and uv.y < 0.28):
			uv.x = rng.randf_range(0.80, 0.95) if rng.randf() > 0.5 else rng.randf_range(0.04, 0.18)
			uv.y = rng.randf_range(0.34, 0.87)
		drop.uv = uv
		drop.radius = rng.randf_range(0.005, 0.011)
		drop.age = 0.0
		drop.life = rng.randf_range(2.0, 4.5)
		drop.streak = streaks_enabled and rng.randf() < 0.34
		drop.gravity = rng.randf_range(.14,.22) if drop.streak else 0.0
		drop.rect.visible = enabled
		return

func _process(delta: float) -> void:
	if cameras.view_index != previous_camera_view:
		if clear_on_view_change and previous_camera_view >= 0: clear_drops()
		previous_camera_view = cameras.view_index
	if cockpit_only and not cameras.cockpit_active:
		clear_drops()
		return
	accumulator = minf(accumulator + delta * rate(), 2.0)
	if accumulator >= 1.0:
		accumulator -= 1.0
		spawn_drop()
	var size := get_viewport().get_visible_rect().size
	var speed := car.linear_velocity.length()
	for drop: Dictionary in drops:
		if drop.life <= 0:
			continue
		drop.age += delta
		var uv: Vector2 = drop.uv
		var base_fall := 0.010 - minf(speed, 60) * 0.0011
		if streaks_enabled: base_fall = 0.006 - minf(speed,60)*.0003
		uv.y += delta * (base_fall + float(drop.get("gravity",0.0))*drop.age)
		uv.x += delta * (uv.x - 0.5) * minf(speed, 60) * 0.0005
		drop.uv = uv
		if drop.age >= drop.life or protected_center(uv) or uv.y < 0.015 or uv.y > 0.98:
			drop.life = 0.0
			drop.rect.visible = false
			continue
		var radius: float = drop.radius * size.y
		var stretch := Vector2(1.0, 1.12 + minf(speed, 60) * 0.008)
		if bool(drop.get("streak",false)): stretch.y += 1.1 + minf(drop.age,1.0)*1.3
		drop.rect.size = Vector2.ONE * radius * 2.0 * stretch
		drop.rect.position = uv * size - drop.rect.size * 0.5
		var fade := smoothstep(0.0, 0.18, drop.age) * (1.0 - smoothstep(drop.life - 0.65, drop.life, drop.age))
		drop.rect.material.set_shader_parameter("opacity", fade * 0.80)
		drop.rect.material.set_shader_parameter("bend", 3.0 + radius * 0.15)

func clear_drops() -> void:
	accumulator = 0.0
	for drop: Dictionary in drops:
		drop.life = 0.0
		drop.rect.visible = false

func set_enabled(value: bool) -> void:
	enabled = value
	set_process(value)
	if not value:
		clear_drops()
