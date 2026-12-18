extends RefCounted

var records: Array[Dictionary] = []
var probes: Array[ReflectionProbe] = []
var probe_origins: Array[Vector3] = []
var rain_modules: Array[Node3D] = []
var old_lenses: Array[MeshInstance3D] = []

func remember(object: Object, values: Dictionary) -> void:
	var previous := {}
	for property: String in values:
		previous[property] = object.get(property)
	records.append({"object": object, "previous": previous, "refined": values})

func configure(session: Node3D) -> void:
	var environment: Environment = session.find_children("*", "WorldEnvironment", false, false)[0].environment
	remember(environment, {"tonemap_exposure": 0.94, "background_energy_multiplier": 0.40,
		"ambient_light_energy": 1.65, "adjustment_contrast": 1.02,
		"ssr_max_steps": 48, "ssr_depth_tolerance": 0.15,
		"ssr_fade_in": 0.20, "ssr_fade_out": 2.5,
		"ssao_radius": 0.30, "ssao_intensity": 0.65,
		"glow_intensity": 0.24, "glow_hdr_threshold": 1.4})
	for sun: DirectionalLight3D in session.find_children("*", "DirectionalLight3D", false, false):
		remember(sun, {"light_energy": 0.28, "light_specular": 0.65,
			"light_angular_distance": 1.4, "shadow_bias": 0.025, "shadow_normal_bias": 0.16,
			"directional_shadow_max_distance": 42.0, "directional_shadow_split_1": 0.10,
			"directional_shadow_split_2": 0.28, "directional_shadow_split_3": 0.55})
	var rig: Node3D = session.get_node("EnvironmentLighting")
	# A long planar road must not use the box-shaped room captures used by
	# the cars. Its own receiver layer uses sky + SSR instead, and is also
	# omitted from static captures to avoid reflecting the road into itself.
	remember(session.asphalt, {"layers": 1 << 10})
	var road_parameters := {"shader_parameter/stable_reflections": true}
	for parameter: String in ["asphalt_albedo", "asphalt_normal"]:
		var image: Image = session.refined_material.get_shader_parameter(parameter).get_image()
		if image.is_compressed():
			image.decompress()
		image.generate_mipmaps(parameter == "asphalt_normal")
		road_parameters["shader_parameter/" + parameter] = ImageTexture.create_from_image(image)
	remember(session.refined_material, road_parameters)
	for lamp: SpotLight3D in rig.lamps:
		remember(lamp, {"light_energy": 11.0, "light_color": Color("ffdbad"),
			"light_size": 0.16, "shadow_bias": 0.015, "shadow_normal_bias": 0.12})
	for probe: ReflectionProbe in rig.find_children("*", "ReflectionProbe", false, false):
		probes.append(probe)
		probe_origins.append(probe.position)
		remember(probe, {"box_projection": false, "blend_distance": 9.0, "reflection_mask": ((1 << 20) - 1) & ~(1 << 10),
			"ambient_mode": ReflectionProbe.AMBIENT_DISABLED, "intensity": 0.75})
	for assembly: PrototypeAssembly in [session.assembly, session.opponent_assembly]:
		refine_materials(assembly)
		build_rain_light(assembly)

func refine_materials(assembly: PrototypeAssembly) -> void:
	for material: StandardMaterial3D in assembly.model.materials.values():
		if material.albedo_color == assembly.identity.primary:
			remember(material, {"roughness": 0.29, "clearcoat": 0.28, "clearcoat_roughness": 0.20})
		elif material.albedo_color == assembly.identity.accent:
			remember(material, {"roughness": 0.28 if material.metallic > 0.5 else 0.40,
				"clearcoat": 0.12, "clearcoat_roughness": 0.27})
		elif material.albedo_color == assembly.model.BLACK:
			remember(material, {"albedo_color": Color("20252c"), "roughness": 0.64})
		elif material.albedo_color == Color("1b1c20"):
			remember(material, {"roughness": 0.78})

func build_rain_light(assembly: PrototypeAssembly) -> void:
	for visual: Node in assembly.model.exterior.get_children():
		if visual is MeshInstance3D and visual.position.is_equal_approx(Vector3(0, 0.35, 2.41)):
			old_lenses.append(visual)
	var module := Node3D.new()
	module.name = "RainLightLED"
	module.position = Vector3(0, 0.37, 2.43)
	assembly.model.exterior.add_child(module)
	var housing := RacingGeometry.box(module, Vector3(0.18, 0.18, 0.045), Vector3.ZERO, Color("14171c"))
	housing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var lens := StandardMaterial3D.new()
	lens.albedo_color = Color("a60704")
	lens.emission_enabled = true
	lens.emission = Color(1.0, 0.001, 0.0005)
	lens.emission_energy_multiplier = 1.0
	lens.roughness = 0.23
	var diode := SphereMesh.new()
	diode.radius = 0.019
	diode.height = 0.038
	diode.radial_segments = 8
	diode.rings = 4
	for row: int in range(3):
		for column: int in range(3):
			var led := MeshInstance3D.new()
			led.mesh = diode
			led.material_override = lens
			led.position = Vector3((column - 1) * 0.05, (row - 1) * 0.05, 0.03)
			led.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			module.add_child(led)
	rain_modules.append(module)

func apply(enabled: bool) -> void:
	for record: Dictionary in records:
		var values: Dictionary = record.refined if enabled else record.previous
		for property: String in values:
			record.object.set(property, values[property])
	for module: Node3D in rain_modules:
		module.visible = enabled
	for lens: MeshInstance3D in old_lenses:
		lens.visible = not enabled
	# Changes to lights/environment do not automatically refresh UPDATE_ONCE
	# probes. Move by a bounded 1 mm to request a one-shot recapture on A/B.
	for i: int in range(probes.size()):
		probes[i].position = probe_origins[i] + (Vector3(0.001, 0, 0) if enabled else Vector3.ZERO)
