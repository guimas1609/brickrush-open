extends RefCounted

static func setup(owner_node: Node3D, night: bool) -> void:
	RenderingServer.directional_shadow_atlas_set_size(8192,false)
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH)
	var world := WorldEnvironment.new()
	world.name="EgyptAtmosphere"
	var env := Environment.new()
	var sky := Sky.new()
	var material := ShaderMaterial.new()
	material.shader=preload("res://assets/shaders/egypt_sky.gdshader")
	material.set_shader_parameter("panorama",preload("res://assets/textures/egypt/desert_panorama_v1.png"))
	material.set_shader_parameter("desert_horizon",preload("res://assets/textures/egypt/desert_horizon_cutout_v1.png"))
	material.set_shader_parameter("night",night)
	material.set_shader_parameter("zenith",Color("101d3c") if night else Color("46648c"))
	material.set_shader_parameter("horizon",Color("48536e") if night else Color("f2b47a"))
	var sun := DirectionalLight3D.new()
	sun.name="DesertMoon" if night else "DesertSun"
	sun.rotation_degrees=Vector3(-32, -32, 0) if night else Vector3(-18,-66,0)
	material.set_shader_parameter("celestial_direction",sun.basis.z)
	sky.sky_material=material
	sky.radiance_size=Sky.RADIANCE_SIZE_128
	env.sky=sky; env.background_mode=Environment.BG_SKY
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("829bc6") if night else Color("c5c7dc")
	env.ambient_light_energy=.46 if night else .42
	env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode=Environment.TONE_MAPPER_ACES
	env.tonemap_exposure=1.0
	env.glow_enabled=true; env.glow_intensity=.23 if night else .10
	env.glow_hdr_threshold=1.5
	env.ssao_enabled=true; env.ssao_radius=.25; env.ssao_intensity=.32
	env.fog_enabled=true
	env.fog_light_color=Color("45536e") if night else Color("cfaf89")
	env.fog_density=.00016 if night else .00010
	env.fog_aerial_perspective=.35; env.fog_sky_affect=.08
	world.environment=env; owner_node.add_child(world)
	sun.light_color=Color("a7bfe8") if night else Color("ffdfb8")
	sun.light_energy=.48 if night else 1.4
	sun.shadow_enabled=true; sun.shadow_bias=.025; sun.shadow_normal_bias=.25
	sun.light_angular_distance=.55
	sun.directional_shadow_max_distance=140
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_split_1=.10; sun.directional_shadow_split_2=.28
	sun.directional_shadow_split_3=.50; sun.directional_shadow_blend_splits=true
	owner_node.add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.name="DesertSkyFill"; fill.rotation_degrees=Vector3(-45,114,0)
	fill.light_color=Color("8ca6d2") if night else Color("b4c8ec")
	fill.light_energy=.12 if night else .25; fill.light_specular=.35
	fill.sky_mode=DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	owner_node.add_child(fill)

static func distant_landscape(parent: Node3D, night: bool) -> void:
	var noise := FastNoiseLite.new()
	noise.seed=7623; noise.frequency=1.0; noise.fractal_octaves=4
	var material := StandardMaterial3D.new()
	material.albedo_color=Color("84777e") if night else Color("ae8875")
	material.roughness=1.0
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	const SEGMENTS := 512
	const RADII := [760.0,1050.0,1500.0,2100.0,2850.0,3650.0,4400.0,5350.0,6500.0]
	for ring in RADII.size():
		for i in SEGMENTS+1:
			var angle := TAU*float(i)/SEGMENTS
			var n := noise.get_noise_2d(cos(angle)*3.7,sin(angle)*3.7)
			var detail := noise.get_noise_2d(cos(angle)*12.0+3.2,sin(angle)*12.0-8.0)
			var peak := pow(clampf(n*.8+.48,0,1),1.5)
			var ridge := peak*540.0+detail*95.0+120.0
			var remote := 380.0+220.0*noise.get_noise_2d(cos(angle)*4.4+10,sin(angle)*4.4-14)
			var height: float=[-55.0,3.0,7.0,15.0,ridge*.06,ridge*.08,8.0,remote*.08,-90.0][ring]
			if ring>1 and ring<6: height+=sin(angle*7.0+ring*1.3)*3.0
			tool.add_vertex(Vector3(cos(angle)*RADII[ring],height,sin(angle)*RADII[ring]))
	for ring in RADII.size()-1:
		for i in SEGMENTS:
			var a := ring*(SEGMENTS+1)+i
			var b := a+SEGMENTS+1
			for index in [a,b,a+1,a+1,b,b+1]: tool.add_index(index)
	tool.generate_normals()
	var mesh := MeshInstance3D.new()
	mesh.name="LayeredDesertHorizon"; mesh.mesh=tool.commit(); mesh.material_override=material
	mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mesh)
