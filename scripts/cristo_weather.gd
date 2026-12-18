extends RefCounted
var profile: WeatherProfile
var rain: GPUParticles3D
var spray: Node3D

func apply_environment(session: Node3D,value: WeatherProfile) -> void:
	profile = value
	var environment: Environment = session.find_children("*","WorldEnvironment",false,false)[0].environment
	var sun: DirectionalLight3D = session.find_children("*","DirectionalLight3D",false,false)[0]
	var material := ShaderMaterial.new()
	material.shader = preload("res://assets/shaders/weather_sky.gdshader")
	material.set_shader_parameter("panorama",value.panorama)
	material.set_shader_parameter("yaw_offset",value.sun_uv.x-.5-value.sun_azimuth_degrees/360.0)
	material.set_shader_parameter("energy",value.sky_energy)
	material.set_shader_parameter("saturation",.62 if value.night else (.46 if value.rainy else .98))
	material.set_shader_parameter("rainy",value.rainy)
	material.set_shader_parameter("night",value.night)
	var sky := Sky.new()
	sky.sky_material = material
	sky.radiance_size = Sky.RADIANCE_SIZE_256
	environment.sky = sky
	environment.background_mode = Environment.BG_SKY
	environment.background_energy_multiplier = 1.0
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	environment.ambient_light_energy = value.ambient_energy*(1.10 if value.rainy else 1.0)
	environment.ambient_light_sky_contribution=.82 if value.rainy else 1.0
	environment.ambient_light_color=Color(.52,.60,.70) if value.night else Color(.70,.76,.82)
	environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	environment.tonemap_exposure = value.exposure
	environment.adjustment_enabled = true
	environment.adjustment_contrast = 1.05 if value.rainy else (1.08 if value.night else 1.09)
	environment.adjustment_saturation = .94 if value.rainy else (.88 if value.night else .93)
	environment.fog_enabled = true
	environment.fog_density = value.fog_density*(.54 if value.rainy else .52)
	environment.fog_light_color = value.fog_color
	environment.fog_aerial_perspective = .09 if value.rainy else .045
	environment.fog_sky_affect = .08
	environment.ssao_enabled = true
	environment.ssao_radius = .65
	environment.ssao_intensity = .85
	environment.ssr_enabled = true
	environment.ssr_max_steps = 32
	environment.ssr_depth_tolerance = .12
	environment.glow_enabled = value.rainy or value.night
	environment.glow_intensity = .32 if value.night else .18
	environment.glow_hdr_threshold = 1.4
	environment.volumetric_fog_enabled = false
	var elevation := PI*(.5-value.sun_uv.y)
	var azimuth := deg_to_rad(value.sun_azimuth_degrees)
	var source := Vector3(sin(azimuth)*cos(elevation),sin(elevation),cos(azimuth)*cos(elevation))
	sun.basis = Basis.looking_at(-source)
	sun.light_energy = value.sun_energy*(1.12 if value.rainy else 1.0)
	sun.light_color = value.sun_color
	sun.light_angular_distance = 3.0 if value.rainy else 1.2
	sun.shadow_enabled = true
	# Four close cascade boundaries cut across the steep, winding road as hard
	# rectangles. Two blended cascades cover the playable view without seams.
	sun.shadow_bias = .045
	sun.shadow_normal_bias = .22
	sun.directional_shadow_max_distance = 120
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_blend_splits = true
	sun.directional_shadow_split_1 = .22
	sun.directional_shadow_split_2 = .5
	sun.directional_shadow_split_3 = .75
	var grade := preload("res://scripts/warm_grade.gd").new()
	grade.configure(session)
	grade.apply(true)

func configure_effects(session: Node3D) -> void:
	if session.assembly.model.has_method("set_surface_wetness"):
		session.assembly.model.set_surface_wetness(profile.wetness)
	var road: MeshInstance3D = session.track.get_node("Generated/Asphalt").get_child(0)
	road.material_override.set_shader_parameter("wetness",profile.wetness)
	road.material_override.set_shader_parameter("night",profile.night)
	if session.selected_map < 2:
		session.track.art.scenery.set_wetness(profile.wetness)
		session.track.art.scenery.set_night_mode(profile.night)
	for light: Light3D in session.find_children("CristoFloodlight*", "Light3D", true, false):
		light.visible = profile.night
	for node: Node in session.get_children():
		if node.get_script()==preload("res://scripts/engine_sound.gd"):
			node.set_rain_ambience_enabled(profile.rainy)
	if DisplayServer.get_name()=="headless" or not profile.rainy: return
	rain = GPUParticles3D.new()
	rain.name = "LocalRain"
	# Rain is exterior-only. Cockpit cameras exclude this layer so the driver
	# sees spray thrown by a nearby rival, never an all-screen rain overlay.
	rain.layers = 1 << 14
	rain.amount = 1200
	rain.lifetime = 1.2
	rain.local_coords = false
	rain.visibility_aabb = AABB(Vector3(-18,-10,-24),Vector3(36,24,48))
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = Vector3(12,5,18)
	process.direction = Vector3(.03,-1,.06)
	process.spread = 2
	process.initial_velocity_min = 14
	process.initial_velocity_max = 20
	process.gravity = Vector3(0,-8,0)
	rain.process_material = process
	var streak := QuadMesh.new()
	streak.size = Vector2(.006,.25)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(.65,.73,.8,.24)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	streak.material = material
	rain.draw_pass_1 = streak
	rain.process_mode = Node.PROCESS_MODE_PAUSABLE
	session.add_child(rain)
	spray = preload("res://scripts/tire_water_spray.gd").new()
	spray.car = session.car
	spray.wetness = profile.wetness
	spray.quality_scale = .75
	session.add_child(spray)

func update(car: RacingCar) -> void:
	if is_instance_valid(rain): rain.position = car.position+Vector3(0,7,0)

