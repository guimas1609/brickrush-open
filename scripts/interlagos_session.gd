extends "res://scripts/session.gd"

var assembly: PrototypeAssembly
var sector_label: Label
var weather_profiles: Array[WeatherProfile] = [preload("res://resources/weather_sun.tres"), preload("res://resources/weather_rain.tres")]
var weather_index := 0
var weather_controller: RefCounted
var rain: GPUParticles3D
var tire_spray: Node3D
var interlagos_puddle_mask: Variant
var last_sector_name := ""
var sector_notice_seconds := 0.0

func _use_lightweight_rendering() -> bool:
	return true

func _create_track() -> RacingTrack:
	return preload("res://scripts/interlagos_track.gd").new()

func _use_prototype_visuals() -> bool:
	return true

func _configure_car_geometry(vehicle: RacingCar) -> void:
	vehicle.geometry_length_scale = 1.12

func _build_environment() -> void:
	var world := WorldEnvironment.new()
	var env := Environment.new()
	var sky := Sky.new()
	var sky_material := ShaderMaterial.new()
	sky_material.shader = preload("res://assets/shaders/weather_sky.gdshader")
	sky_material.set_shader_parameter("panorama", preload("res://assets/textures/interlagos/sao_paulo_panorama_2to1.png"))
	sky_material.set_shader_parameter("distant_landscape", true)
	var profile := weather_profiles[1 if GameSelection.selected_weather == "rain" else 0]
	weather_index = 1 if profile.rainy else 0
	# Weather profiles were tuned against HDR panoramas; Interlagos uses an LDR
	# photographic panorama for both climates, so keep its exposure independent.
	sky_material.set_shader_parameter("energy", 0.85 if profile.rainy else 1.2)
	sky_material.set_shader_parameter("saturation", .46 if profile.rainy else .98)
	sky_material.set_shader_parameter("rainy", profile.rainy)
	sky.sky_material = sky_material
	env.background_mode = Environment.BG_SKY; env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color("d5dce0") if not profile.rainy else Color("b5c0c8"); env.ambient_light_energy = profile.ambient_energy
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES; env.fog_enabled = true; env.fog_light_color = profile.fog_color; env.fog_density = profile.fog_density * .54
	env.fog_sky_affect = 0.0
	world.environment = env; add_child(world)
	var sun := DirectionalLight3D.new(); sun.name = "InterlagosSun"; sun.rotation_degrees = Vector3(-38, -32, 0); sun.light_color = Color("fff0d4") if not profile.rainy else profile.sun_color; sun.light_energy = profile.sun_energy; sun.shadow_enabled = true; sun.directional_shadow_max_distance = 160; sun.light_angular_distance = 3.0 if profile.rainy else 1.2; sun.shadow_bias = .045; sun.shadow_normal_bias = .22; add_child(sun)
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_blend_splits = true
	sun.directional_shadow_split_1 = 0.10
	sun.directional_shadow_split_2 = 0.28
	sun.directional_shadow_split_3 = 0.52
	sun.shadow_bias = 0.025
	sun.shadow_normal_bias = 0.16
	RenderingServer.directional_shadow_atlas_set_size(8192, false)
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH)

func _ready() -> void:
	super._ready()
	_apply_interlagos_shadow_quality()
	assembly = PrototypeAssembly.new(); assembly.car = car; assembly.identity = GameSelection.selected_identity(); car.add_child(assembly); assembly.configure_camera(cameras)
	GameSelection.launched_from_menu = false
	var crash := preload("res://scripts/lego_crash.gd").new(); crash.name = "LegoCrash"; crash.car = car; crash.model = assembly.model; crash.cameras = cameras; crash.recovery_owner = self; car.add_child(crash)
	cameras.chase.far = 1500.0; cameras.distant.far = 1500.0; cameras.cockpit.far = 1500.0; cameras.set_view(1)
	var speed_effect := _add_driving_effects()
	if is_instance_valid(speed_effect): speed_effect.call("configure_weather_blur",5,1.42 if weather_profiles[weather_index].rainy else 1.12)
	_setup_weather_effects()
	_start_online_race()
	sector_label = Label.new()
	sector_label.name = "InterlagosSectorNotice"
	sector_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	sector_label.offset_left = -250
	sector_label.offset_right = 250
	sector_label.offset_top = 22
	sector_label.offset_bottom = 56
	sector_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sector_label.add_theme_font_size_override("font_size", 18)
	sector_label.add_theme_color_override("font_color", Color("ffcf52"))
	sector_label.add_theme_color_override("font_shadow_color", Color("101a24"))
	sector_label.add_theme_constant_override("shadow_offset_x", 2)
	sector_label.add_theme_constant_override("shadow_offset_y", 2)
	hud.get_parent().add_child(sector_label)
	sector_label.hide()
	if GameSelection.selected_mode in ["ai", "spectator"]:
		var grid := preload("res://scripts/ai_grid.gd").new(); grid.name = "AiGrid"; grid.session = self; grid.roster = GameSelection.identities(); add_child(grid)
	DisplayServer.window_set_title("Brick Rush · Autódromo de Interlagos")

func _apply_interlagos_shadow_quality() -> void:
	preload("res://scripts/interlagos_visuals.gd").apply(self, GameSelection.graphics_quality)

func _exit_tree() -> void:
	preload("res://scripts/interlagos_visuals.gd").restore(_use_lightweight_rendering())

func _setup_weather_effects() -> void:
	var profile := weather_profiles[weather_index]
	var road := track.get_node_or_null("Generated/Asphalt")
	if road and road.get_child_count() > 0:
		var road_mesh := road.get_child(0) as MeshInstance3D
		var material := road_mesh.material_override as ShaderMaterial
		if material and material.shader.code.contains("uniform float wetness"):
			material.set_shader_parameter("wetness", profile.wetness)
			material.set_shader_parameter("dry_specular", .28)
			material.set_shader_parameter("aggregate_strength", .45)
			material.set_shader_parameter("distance_fade_asphalt", true)
			material.set_shader_parameter("shared_puddle_mask", profile.rainy)
			if profile.rainy:
				interlagos_puddle_mask=preload("res://scripts/interlagos_puddle_mask.gd").new()
				interlagos_puddle_mask.build(track)
				material.set_shader_parameter("puddle_mask",interlagos_puddle_mask.texture)
				material.set_shader_parameter("puddle_mask_bounds",Vector4(interlagos_puddle_mask.bounds.position.x,interlagos_puddle_mask.bounds.position.y,interlagos_puddle_mask.bounds.size.x,interlagos_puddle_mask.bounds.size.y))
	if is_instance_valid(assembly.model) and assembly.model.has_method("set_surface_wetness"):
		assembly.model.set_surface_wetness(profile.wetness)
	if engine_sound and engine_sound.has_method("set_rain_ambience_enabled"):
		engine_sound.set_rain_ambience_enabled(profile.rainy)
	if profile.rainy:
		rain = _make_rain()
		rain.name = "InterlagosRain"
		add_child(rain)
		rain.position = car.position + Vector3(0, 7, 0)
		tire_spray = preload("res://scripts/tire_water_spray.gd").new()
		tire_spray.car = car
		tire_spray.wetness = profile.wetness
		tire_spray.quality_scale = .48
		tire_spray.shared_asphalt_mask = true
		add_child(tire_spray)
		tire_spray.call("configure_shared_asphalt_mask",interlagos_puddle_mask.image,interlagos_puddle_mask.bounds)
		var lens := preload("res://scripts/lens_water.gd").new()
		lens.name = "InterlagosLensWater"
		lens.car = car
		lens.cameras = cameras
		lens.spray_active = true
		lens.cockpit_rate_scale = 1.35
		lens.clear_on_view_change = true
		lens.streaks_enabled = true
		add_child(lens)

func _make_rain() -> GPUParticles3D:
	var particles := GPUParticles3D.new()
	particles.layers = 1 << 14
	particles.amount = 900
	particles.lifetime = 1.2
	particles.local_coords = false
	particles.visibility_aabb = AABB(Vector3(-18,-10,-24), Vector3(36,24,48))
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = Vector3(12,5,18)
	process.direction = Vector3(.03,-1,.06); process.spread = 2
	process.initial_velocity_min = 14; process.initial_velocity_max = 20; process.gravity = Vector3(0,-8,0)
	particles.process_material = process
	var streak := QuadMesh.new(); streak.size = Vector2(.006,.25)
	var material := StandardMaterial3D.new(); material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(.65,.73,.8,.24); material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; material.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	streak.material = material; particles.draw_pass_1 = streak
	return particles

func _process(delta: float) -> void:
	super._process(delta)
	if is_instance_valid(rain) and is_instance_valid(car): rain.position = car.position + Vector3(0,7,0)
	if is_instance_valid(assembly): assembly.cockpit_visible = cameras.cockpit_active
	if is_instance_valid(car) and is_instance_valid(track):
		var progress := float(track.distances[track.nearest_index(car.position)]) / maxf(1.0, track.length_m)
		var sector := "SUBIDA DOS BOXES" if progress >= 0.71 else ("MIOLO" if progress >= 0.31 else ("CURVA DO LAGO" if progress >= 0.27 else ("DESCIDA DO LAGO" if progress >= 0.25 else ("RETA OPOSTA" if progress >= 0.12 else ("CURVA DO SOL" if progress >= 0.075 else "S DO SENNA")))))
		if sector != last_sector_name:
			last_sector_name = sector
			sector_notice_seconds = 3.0
			sector_label.text = "INTERLAGOS  ·  %s" % sector
			sector_label.show()
		else:
			sector_notice_seconds = maxf(0.0, sector_notice_seconds - delta)
			if sector_notice_seconds == 0.0: sector_label.hide()

