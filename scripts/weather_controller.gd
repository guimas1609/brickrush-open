extends RefCounted

# Revised after the first 1080p measurements missed 60/45 FPS in rain.
# Preserve contact shadows and six shared static captures.
const SINGLE_QUALITY := {"ssr":32,"rain":1200,"spray":.75,"lod":.80,"near":3}
const SPLIT_QUALITY := {"ssr":16,"rain":600,"spray":.375,"lod":.55,"near":2}

func quality() -> Dictionary:
	return SPLIT_QUALITY if session.local_players else SINGLE_QUALITY

var session: Node3D
var profile: WeatherProfile
var environment: Environment
var sun: DirectionalLight3D
var rig: Node3D
var skies: Dictionary = {}
var surfaces: Array[ShaderMaterial] = []
var fixtures: Array[StandardMaterial3D] = []
var probe_origins: Array[Vector3] = []
var generation := 0
var stage := 1
var baseline_asphalt: ShaderMaterial
var experimental_asphalt: ShaderMaterial
var complete_asphalt: ShaderMaterial
var car_finishes: Array[Dictionary] = []
var halo_finishes: Array[StandardMaterial3D] = []
var fences: Array[Dictionary] = []
var tree_finishes: Array[Dictionary] = []
var concrete_finishes: Array[Dictionary] = []
var beads: ImageTexture
var bead_roughness: ImageTexture

func configure(owner_session: Node3D) -> void:
	session = owner_session
	environment = session.find_children("*","WorldEnvironment",false,false)[0].environment
	sun = session.find_children("*","DirectionalLight3D",false,false)[0]
	rig = session.get_node("EnvironmentLighting")
	rig.look = rig.look.duplicate()
	baseline_asphalt = session.baseline_material.duplicate()
	experimental_asphalt = session.refined_material.duplicate()
	complete_asphalt = ShaderMaterial.new()
	complete_asphalt.shader = preload("res://assets/shaders/weather_asphalt.gdshader")
	for name: String in ["asphalt_albedo","asphalt_normal"]:
		complete_asphalt.set_shader_parameter(name,session.refined_material.get_shader_parameter(name))
	var copies := {}
	for node: MeshInstance3D in session.track.find_children("*","MeshInstance3D",true,false):
		var material := node.material_override as ShaderMaterial
		if material and material.shader.code.contains("uniform float wetness"):
			var key := material.get_instance_id()
			if not copies.has(key):
				copies[key] = material.duplicate()
				surfaces.append(copies[key])
				if material.get_shader_parameter("surface_kind")==3:
					concrete_finishes.append({"material":copies[key],"original":material.shader})
			node.material_override = copies[key]
	var fixture_copies := {}
	for node: MeshInstance3D in rig.find_children("*","MeshInstance3D",false,false):
		var material := node.material_override as StandardMaterial3D
		if material and material.emission_enabled:
			var key := material.get_instance_id()
			if not fixture_copies.has(key):
				fixture_copies[key] = material.duplicate()
				fixtures.append(fixture_copies[key])
			node.material_override = fixture_copies[key]
	for probe: ReflectionProbe in session.lighting_pass.probes:
		probe_origins.append(probe.position)
	configure_finishes()

func configure_finishes() -> void:
	var image := preload("res://assets/textures/water_beads_normal.png").get_image()
	if image.is_compressed():
		image.decompress()
	var rough := Image.create(image.get_width(),image.get_height(),false,Image.FORMAT_RGBA8)
	for y: int in range(image.get_height()):
		for x: int in range(image.get_width()):
			var pixel := image.get_pixel(x,y)
			var relief := Vector2(pixel.r-.5,pixel.g-.5).length()
			var value := clampf(1.0-relief*1.2,.60,1.0)
			rough.set_pixel(x,y,Color(value,value,value,1))
	image.generate_mipmaps(true)
	rough.generate_mipmaps()
	beads = ImageTexture.create_from_image(image)
	bead_roughness = ImageTexture.create_from_image(rough)
	for assembly: PrototypeAssembly in [session.assembly,session.opponent_assembly]:
		for material: StandardMaterial3D in assembly.model.materials.values():
			var paint: bool = material.albedo_color==assembly.identity.primary
			var accent: bool = material.albedo_color==assembly.identity.accent
			if paint or accent:
				car_finishes.append({"material":material,"paint":paint,"metal":material.metallic,
					"roughness":material.roughness,"clearcoat":material.clearcoat,"coat_roughness":material.clearcoat_roughness})
		var halo: StandardMaterial3D
		for node: Node in assembly.model.exterior.get_children():
			if node is MeshInstance3D and node.mesh is CylinderMesh and node.position.y>.75:
				var original := node.material_override as StandardMaterial3D
				if not original or (original.albedo_color!=assembly.model.BLACK and original.albedo_color!=Color("20252c")):
					continue
				if not halo:
					halo = original.duplicate() as StandardMaterial3D
					halo_finishes.append(halo)
				node.material_override = halo
	var fence := ShaderMaterial.new()
	fence.shader = preload("res://assets/shaders/weather_fence.gdshader")
	for node: MeshInstance3D in session.track.find_children("*","MeshInstance3D",true,false):
		var material := node.material_override as ShaderMaterial
		if material and material.shader==preload("res://assets/shaders/chainlink.gdshader"):
			fences.append({"node":node,"original":material,"refined":fence})
	for mesh: ArrayMesh in [session.scenery_pass.near_mesh,session.scenery_pass.forest_mesh]:
		for i: int in range(mesh.get_surface_count()):
			var material := mesh.surface_get_material(i) as StandardMaterial3D
			if material:
				tree_finishes.append({"material":material,"color":material.albedo_color,"roughness":material.roughness})

func apply_finishes() -> void:
	var detailed := stage>=3
	var wet := detailed and profile.rainy
	for record: Dictionary in car_finishes:
		var material: StandardMaterial3D = record.material
		material.metallic = record.metal
		if detailed:
			material.roughness = .32 if record.paint else (.25 if record.metal>.5 else .39)
			material.clearcoat = .28 if wet else .38
			material.clearcoat_roughness = .32 if wet else .26
		else:
			material.roughness = record.roughness
			material.clearcoat = record.clearcoat
			material.clearcoat_roughness = record.coat_roughness
		material.normal_enabled = wet
		material.normal_texture = beads if wet else null
		material.normal_scale = .42
		material.roughness_texture = bead_roughness if wet else null
		material.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
		material.uv1_triplanar = wet
		material.uv1_world_triplanar = false
		material.uv1_scale = Vector3(6,6,6) if wet else Vector3.ONE
	for halo: StandardMaterial3D in halo_finishes:
		halo.roughness = .40 if wet else .60
		halo.normal_enabled = wet
		halo.normal_texture = beads if wet else null
		halo.normal_scale = .30
		halo.uv1_triplanar = wet
		halo.uv1_world_triplanar = false
		halo.uv1_scale = Vector3(6,6,6)
	for record: Dictionary in fences:
		record.node.material_override = record.refined if detailed and session.scenery_enabled else record.original
	for record: Dictionary in concrete_finishes:
		record.material.shader = preload("res://assets/shaders/weather_concrete.gdshader") if detailed else record.original
	for record: Dictionary in tree_finishes:
		var material: StandardMaterial3D = record.material
		material.albedo_color = record.color*(Color(.87,.92,.90,1) if profile.rainy else Color(.96,1,.93,1)) if detailed else record.color
		material.roughness = .91 if detailed else record.roughness
	# Model-specific moulded plastics keep their own calibrated finish.
	for assembly: PrototypeAssembly in [session.assembly,session.opponent_assembly]:
		if assembly.model.has_method("set_surface_wetness"):
			assembly.model.set_surface_wetness(profile.wetness)

func sky_for(value: WeatherProfile) -> Sky:
	var key := value.get_instance_id()
	if not skies.has(key):
		var material := ShaderMaterial.new()
		material.shader = preload("res://assets/shaders/weather_sky.gdshader")
		material.set_shader_parameter("panorama",value.panorama)
		material.set_shader_parameter("yaw_offset",value.sun_uv.x-.5-value.sun_azimuth_degrees/360.0)
		material.set_shader_parameter("energy",value.sky_energy)
		material.set_shader_parameter("saturation",.35 if value.rainy else .98)
		material.set_shader_parameter("rainy",value.rainy)
		var sky := Sky.new()
		sky.sky_material = material
		sky.radiance_size = Sky.RADIANCE_SIZE_256
		sky.process_mode = Sky.PROCESS_MODE_QUALITY
		skies[key] = sky
	return skies[key]

func apply_profile(value: WeatherProfile, visual_stage: int = 3) -> void:
	profile = value
	stage = visual_stage
	var wet := profile.rainy
	var split: bool = session.local_players
	var revised: bool = session.review_enabled
	environment.sky = sky_for(value)
	environment.background_mode = Environment.BG_SKY
	environment.background_energy_multiplier = 1.0
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	environment.ambient_light_energy = profile.ambient_energy*(1.0 if revised else .86)
	environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	environment.tonemap_exposure = profile.exposure*(1.0 if revised else .96)
	environment.adjustment_enabled = true
	environment.adjustment_contrast = 1.06 if revised else 1.02
	environment.adjustment_saturation = .97 if wet else 1.01
	# F6 is intentionally restrained, especially in the clear afternoon.
	environment.adjustment_color_correction = session.warm_grade.texture if session.warm_enabled else null
	environment.volumetric_fog_enabled = false
	environment.fog_enabled = true
	environment.fog_density = profile.fog_density
	environment.fog_light_color = profile.fog_color
	environment.fog_aerial_perspective = .13 if wet else .07
	environment.fog_sky_affect = .08
	environment.ssr_enabled = true
	environment.ssr_max_steps = quality().ssr
	environment.ssr_depth_tolerance = .12
	environment.ssr_fade_in = .18
	environment.ssr_fade_out = 2.5
	environment.ssao_enabled = true
	environment.ssao_radius = .30
	environment.ssao_intensity = .65
	environment.glow_enabled = wet
	environment.glow_intensity = .18
	environment.glow_hdr_threshold = 1.8
	var elevation := PI*(.5-profile.sun_uv.y)
	var azimuth := deg_to_rad(profile.sun_azimuth_degrees)
	var source_direction := Vector3(sin(azimuth)*cos(elevation),sin(elevation),cos(azimuth)*cos(elevation))
	sun.basis = Basis.looking_at(-source_direction)
	sun.light_energy = profile.sun_energy
	sun.light_color = profile.sun_color
	sun.light_specular = .9 if revised else .65
	sun.light_angular_distance = 5.0 if wet else 1.2
	sun.shadow_enabled = true
	# Curved, shallow wing profiles need enough normal offset to avoid
	# diagonal self-shadow bands. SSAO retains the tire/contact detail.
	sun.shadow_bias = .08
	sun.shadow_normal_bias = 1.0
	sun.directional_shadow_max_distance = 45.0
	rig.look.shadow_lamps = 3 if wet else 0
	rig.desired.clear()
	rig.elapsed = 1.0
	for lamp: SpotLight3D in rig.lamps:
		lamp.visible = wet
		lamp.light_energy = profile.lamp_energy
		lamp.light_color = Color("ffd7a1")
		lamp.light_size = .20
		lamp.light_specular = .28
		lamp.shadow_enabled = false
		lamp.shadow_opacity = 0
	for fixture: StandardMaterial3D in fixtures:
		fixture.emission_enabled = wet
		fixture.albedo_color = Color("fff0db") if wet else Color("7c8585")
		fixture.emission = Color("ffd49a")
		fixture.emission_energy_multiplier = 3.2 if wet else 0
	for material: ShaderMaterial in surfaces:
		material.set_shader_parameter("wetness",profile.wetness)
	baseline_asphalt.set_shader_parameter("wetness",profile.wetness)
	experimental_asphalt.set_shader_parameter("wetness",profile.wetness)
	complete_asphalt.set_shader_parameter("wetness",profile.wetness)
	complete_asphalt.set_shader_parameter("puddle_roughness",.20 if split else .14)
	if session.refined:
		session.asphalt.material_override = complete_asphalt if stage>=2 else experimental_asphalt
	else:
		session.asphalt.material_override = baseline_asphalt
	session.asphalt.layers = 1<<10
	for i: int in range(session.lighting_pass.probes.size()):
		var probe: ReflectionProbe = session.lighting_pass.probes[i]
		probe.update_mode = ReflectionProbe.UPDATE_ONCE
		probe.cull_mask = 1<<9
		probe.reflection_mask = ((1<<20)-1)&~(1<<10)
		probe.box_projection = false
		probe.intensity = .85 if wet else .75
		probe.position = probe_origins[i]+Vector3(0,.001 if generation%2==0 else -.001,0)
	generation += 1
	if session.scenery_pass:
		session.scenery_pass.lod_distance_scale = quality().lod
		session.scenery_pass.near_chunk_limit = quality().near
		session.scenery_pass.build_lods()
	apply_finishes()
	apply_effects()
	update_labels()

func apply_effects() -> void:
	if not profile:
		return
	var wet := profile.rainy
	if is_instance_valid(session.rain):
		var rain: GPUParticles3D = session.rain
		var count: int = quality().rain
		if rain.amount!=count:
			rain.amount = count
		rain.visible = wet
		if rain.emitting!=wet:
			rain.emitting = wet
			if not wet:
				rain.restart()
				rain.emitting = false
	for spray: Node3D in session.tire_sprays:
		spray.wetness = profile.wetness
		spray.quality_scale = quality().spray
		spray.set_enabled(wet and session.spray_enabled)
	for lens: CanvasLayer in session.lenses:
		lens.wetness = profile.wetness
		lens.spray_active = wet and session.spray_enabled
		lens.set_enabled(wet and session.lens_enabled)
	if session.audio_driver:
		session.audio_driver.set_rain_ambience_enabled(wet)

func update_labels() -> void:
	var tag := "CHUVA" if profile.rainy else "SOL — SECO"
	session.lab_label.text = "B: piso "+("REFINADO" if session.refined else "BASE")+" · circuito inteiro · "+tag
	session.lighting_label.text = "L: luz "+("REFINADA" if session.review_enabled else "BASE DO CLIMA")+" · "+tag
	session.water_label.text = "G: spray "+("ATIVO" if profile.rainy and session.spray_enabled else "DESLIGADO")
	session.lens_label.text = "K: lente "+("ATIVA · J limpa J1 · Delete limpa J2" if profile.rainy and session.lens_enabled else "SEM ÁGUA")
	session.color_label.text = "F6: cor "+("QUENTE SUAVE" if session.warm_enabled else "NEUTRA")+" · "+tag
