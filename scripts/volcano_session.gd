extends "res://scripts/session.gd"

var assembly: PrototypeAssembly
var sector_label: Label
var last_safe_index := 0
var recovery_active := false
var recovery_timer := 0.0
var recovery_transform := Transform3D.IDENTITY

func _create_track() -> RacingTrack:
	return preload("res://scripts/volcano_track.gd").new()

func _build_environment() -> void:
	var world := WorldEnvironment.new()
	var env := Environment.new()
	var sky := Sky.new()
	var sky_material := PanoramaSkyMaterial.new()
	sky_material.panorama = load("res://assets/textures/volcano_panorama_4k.png") if ResourceLoader.exists("res://assets/textures/volcano_panorama_4k.png") else ImageTexture.create_from_image(Image.load_from_file("res://assets/textures/volcano_panorama_4k.png"))
	sky.sky_material = sky_material
	env.background_mode = Environment.BG_SKY; env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("c0c8c1"); env.ambient_light_energy = 0.62
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true; env.glow_intensity = 0.12; env.glow_hdr_threshold = 1.6
	env.fog_enabled = true; env.fog_light_color = Color("58423d"); env.fog_density = 0.000045; env.fog_aerial_perspective = 0.04; env.fog_sky_affect = 0.0
	world.environment = env; add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-31, -28, 0); sun.light_color = Color("fff2dc"); sun.light_energy = 0.90; sun.shadow_enabled = true; sun.directional_shadow_max_distance = 320
	add_child(sun)

func _use_prototype_visuals() -> bool:
	return true

func _ready() -> void:
	super._ready()
	GameSelection.reverse_track = false
	GameSelection.launched_from_menu = false
	assembly = PrototypeAssembly.new(); assembly.car = car; assembly.identity = GameSelection.selected_identity()
	car.add_child(assembly); assembly.configure_camera(cameras); cameras.set_view(1)
	cameras.chase.far = 2400.0
	cameras.distant.far = 2400.0
	var crash := preload("res://scripts/lego_crash.gd").new()
	crash.car = car; crash.model = assembly.model; crash.cameras = cameras; crash.recovery_owner = self
	car.add_child(crash)
	_add_driving_effects()
	sector_label = Label.new()
	sector_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	sector_label.offset_left = -260; sector_label.offset_right = 260; sector_label.offset_top = 32; sector_label.offset_bottom = 94
	sector_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sector_label.add_theme_font_size_override("font_size", 20)
	sector_label.add_theme_color_override("font_color", Color("ffb343"))
	hud.get_parent().add_child(sector_label)
	if GameSelection.selected_mode == "ai":
		var grid := preload("res://scripts/ai_grid.gd").new()
		grid.name = "AiGrid"; grid.session = self; grid.roster = GameSelection.identities(); add_child(grid)
	DisplayServer.window_set_title("Brick Rush · Vulcão em Erupção")
	for player: AnimationPlayer in find_children("*", "AnimationPlayer", true, false):
		if not player.get_animation_list().is_empty(): player.play(player.get_animation_list()[0])
		print("CENTERLINE rio_m=1845.252101 volcano_m=", track.get("length_m"), " ratio=", float(track.get("length_m")) / 1845.252101, " min_s_radius_m=", track.call("minimum_s_curve_radius"))

func _process(delta: float) -> void:
	super._process(delta)
	if recovery_active and not get_tree().paused:
		recovery_timer -= delta
		if recovery_timer <= 0.0:
			car.linear_velocity = Vector3.ZERO; car.angular_velocity = Vector3.ZERO
			car.control_locked = false; car.freeze = false
			recovery_active = false
			cameras.reset_feedback()
	if is_instance_valid(sector_label) and is_instance_valid(car):
		var index: int = track.nearest_index(car.global_position)
		sector_label.text = track.sector_name(index)
		if recovery_active: sector_label.text += "  ·  RECUPERAÇÃO"

func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if get_tree().paused or recovery_active or not is_instance_valid(car): return
	var track_index: int = track.nearest_index(car.global_position)
	var frame: Transform3D = track.road_transform(track_index)
	var road_sides: PackedVector3Array = track.get("road_sides")
	var lateral := absf((car.global_position - track.points[track_index]).dot(road_sides[track_index]))
	var boundaries: Array[int] = track.get("sector_boundaries")
	var in_rock_sector := boundaries.size() >= 5 and track_index >= boundaries[3] and track_index < boundaries[4]
	car.set_meta("volcanic_rock_vibration", in_rock_sector and car.grounded_wheels > 0)
	if car.grounded_wheels >= 2 and lateral < 6.0 and car.global_basis.y.dot(frame.basis.y) > 0.72 and track.is_on_circuit(car.global_position):
		last_safe_index = track_index

func _update_fall_recovery(_delta: float) -> void:
	var nearest := track.nearest_index(car.global_position)
	var road_height: float = track.points[nearest].y
	if car.global_position.y < road_height - 14.0 and not recovery_active:
		_begin_recovery()

func _reset() -> void:
	if not recovery_active:
		_begin_recovery()

func _begin_recovery() -> void:
	if recovery_active or not is_instance_valid(car): return
	var volcano := track as Node
	var recovery_index: int = last_safe_index
	if volcano.has_method("is_jump_zone") and volcano.is_jump_zone(car.global_position):
		recovery_index = volcano.recovery_index(car.global_position)
	else:
		# Recover behind the last safe marker to avoid skipping gates after a fall.
		var distance_table: PackedFloat32Array = track.get("distances")
		recovery_index = track.index_at_distance(distance_table[last_safe_index] - 5.0)
	var occupied_transform: Transform3D = track.road_transform(recovery_index)
	for offset in range(0, track.points.size(), 3):
		var candidate := posmod(recovery_index + offset, track.points.size())
		var candidate_transform: Transform3D = track.road_transform(candidate)
		var occupied := false
		for other: Node in get_tree().get_nodes_in_group("racing_cars"):
			if other != car and other is RacingCar and candidate_transform.origin.distance_to((other as RacingCar).global_position) < 9.0:
				occupied = true; break
		if not occupied:
			occupied_transform = candidate_transform; recovery_index = candidate; break
	# Preserve lap/checkpoint state. A recovery moves the car; only crossing valid gates advances the race.
	car.freeze = false
	car.reset_to(occupied_transform)
	car.global_transform = track.global_transform * occupied_transform
	car.reset_requested = false
	car.linear_velocity = Vector3.ZERO; car.angular_velocity = Vector3.ZERO
	car.freeze = true; car.control_locked = true
	recovery_transform = occupied_transform
	recovery_active = true; recovery_timer = 2.0
	last_safe_index = recovery_index
	off_track_seconds = 0.0; damage_message = "Recuperação · carro alinhado na pista"
	cameras.reset_feedback()

