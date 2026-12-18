extends "res://scripts/session.gd"

var assembly: PrototypeAssembly
var orbiters: Array[Node3D] = []
var orbital_clock := 0.0

func _create_track() -> RacingTrack:
	return preload("res://scripts/saturn_track.gd").new()

func _use_prototype_visuals() -> bool:
	return true

func _configure_car_geometry(vehicle: RacingCar) -> void:
	vehicle.geometry_length_scale = 1.12

func _build_environment() -> void:
	var world := WorldEnvironment.new(); world.name = "SpaceEnvironment"; var environment := Environment.new(); var sky := Sky.new(); var shader := ShaderMaterial.new()
	shader.shader = preload("res://assets/shaders/saturn_sky.gdshader"); sky.sky_material = shader; environment.background_mode=Environment.BG_SKY; environment.sky=sky
	environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR; environment.ambient_light_color=Color("9fb4d0"); environment.ambient_light_energy=.75
	environment.tonemap_mode=Environment.TONE_MAPPER_ACES; environment.glow_enabled=true; environment.glow_intensity=.16; environment.glow_hdr_threshold=1.4
	world.environment=environment; add_child(world)
	var sun := DirectionalLight3D.new(); sun.name="SaturnSun"; sun.rotation_degrees=Vector3(-38,-48,0); sun.light_color=Color("ffe2b0"); sun.light_energy=1.25; sun.shadow_enabled=true; sun.directional_shadow_max_distance=200; add_child(sun)

func _ready() -> void:
	super._ready()
	assembly=PrototypeAssembly.new(); assembly.car=car; assembly.identity=GameSelection.selected_identity(); car.add_child(assembly); assembly.configure_camera(cameras)
	GameSelection.launched_from_menu=false
	var crash := preload("res://scripts/lego_crash.gd").new(); crash.name = "LegoCrash"; crash.car = car; crash.model = assembly.model; crash.cameras = cameras; crash.recovery_owner = self; car.add_child(crash)
	cameras.chase.far=8000; cameras.distant.far=8000; cameras.cockpit.far=8000; cameras.set_view(1)
	_build_saturn()
	_build_distant_moons()
	_build_orbital_traffic()
	_add_driving_effects()
	_start_online_race()
	if GameSelection.selected_mode in ["ai", "spectator"]:
		var grid := preload("res://scripts/ai_grid.gd").new(); grid.name="AiGrid"; grid.session=self; grid.roster=GameSelection.identities(); add_child(grid)
	DisplayServer.window_set_title("Brick Rush · Anéis de Saturno")

func _build_saturn() -> void:
	var planet_center := Vector3(0,-4,0)
	var planet := MeshInstance3D.new(); planet.name = "SaturnPlanet3D"
	var globe := SphereMesh.new(); globe.radius=500.0; globe.height=1000.0; globe.radial_segments=128; globe.rings=64; planet.mesh=globe
	var material := ShaderMaterial.new(); material.shader=preload("res://assets/shaders/saturn_planet_real.gdshader")
	material.set_shader_parameter("clouds",preload("res://assets/textures/saturn/saturn_clouds_v3.png")); material.set_shader_parameter("sun_direction",$SaturnSun.basis.z)
	planet.material_override=material; planet.position=planet_center; planet.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(planet)
	_build_planet_rings(planet_center)
	_build_ring_ice(planet_center)
	var rock_mesh := SphereMesh.new(); rock_mesh.radius=1; rock_mesh.height=2; rock_mesh.radial_segments=7; rock_mesh.rings=4
	var rock_mat := StandardMaterial3D.new(); rock_mat.albedo_color=Color("858b92"); rock_mat.albedo_texture=preload("res://assets/textures/rock/rock_01_diff_1k.jpg"); rock_mat.roughness=1.0; rock_mesh.material=rock_mat
	var instances := MultiMesh.new(); instances.transform_format=MultiMesh.TRANSFORM_3D; instances.mesh=rock_mesh; instances.instance_count=100
	var random := RandomNumberGenerator.new(); random.seed=4096
	for i in instances.instance_count:
		var angle := random.randf_range(0,TAU); var distance := random.randf_range(600,1900)
		var at := Vector3(cos(angle)*distance,random.randf_range(-28,18),sin(angle)*distance)
		var size := random.randf_range(3,18); var scale := Vector3(size,size*random.randf_range(.45,1),size*random.randf_range(.6,1.3))
		instances.set_instance_transform(i,Transform3D(Basis.from_euler(Vector3(random.randf(),random.randf(),random.randf())).scaled(scale),at))
	var field := MultiMeshInstance3D.new(); field.name="RingIceAndRocks"; field.multimesh=instances; field.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(field)
	_build_near_ring_debris(rock_mesh)
	_build_ring_shoulder_ice(rock_mesh)

func _build_orbital_traffic() -> void:
	# Distant service craft orbit outside the road and have no physics bodies.
	for index in range(5):
		var craft := Node3D.new(); craft.name = "OrbitalServiceCraft_%d" % index; add_child(craft)
		RacingGeometry.box(craft, Vector3(5.5, 1.4, 10.0), Vector3.ZERO, Color("607d89"))
		RacingGeometry.box(craft, Vector3(12.0, .35, 3.0), Vector3(0, -.15, 1.0), Color("2a5065"))
		RacingGeometry.box(craft, Vector3(2.3, .55, 3.0), Vector3(0, .8, -1.2), Color("a6d6dd"))
		for side in [-1.0, 1.0]:
			var light := RacingGeometry.box(craft, Vector3(.8,.65,.3), Vector3(side*1.75,0,5.1), Color("8eeeff"))
			var glow := light.material_override as StandardMaterial3D; glow.emission_enabled = true; glow.emission = Color("34ceff"); glow.emission_energy_multiplier = 3.0
		orbiters.append(craft)
	_update_orbital_traffic(0.0)

func _update_orbital_traffic(delta: float) -> void:
	orbital_clock += delta
	for index in orbiters.size():
		var angle := float(index) * TAU / float(orbiters.size()) + orbital_clock * (.009 + float(index % 2) * .002)
		var radius := 810.0 + float(index % 3) * 55.0
		var craft := orbiters[index]
		craft.position = Vector3(cos(angle) * radius, 38.0 + 8.0 * sin(orbital_clock * .12 + index), sin(angle) * radius)
		craft.rotation.y = -angle

func _build_distant_moons() -> void:
	# Small, distant silhouettes give the open side of the circuit depth.
	var moon_material := StandardMaterial3D.new()
	moon_material.albedo_color = Color("b5adb0"); moon_material.albedo_texture = preload("res://assets/textures/rock/rock_01_diff_1k.jpg")
	moon_material.roughness = 1.0
	for spec in [[Vector3(1000, 520, 2600), 165.0], [Vector3(-2100, 340, -1550), 90.0]]:
		var body := MeshInstance3D.new(); body.name = "DistantMoon"
		var sphere := SphereMesh.new(); sphere.radius = spec[1]; sphere.height = spec[1] * 2.0; sphere.radial_segments = 48; sphere.rings = 24
		body.mesh = sphere; body.material_override = moon_material; body.position = spec[0]; body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(body)

func _build_planet_rings(center: Vector3) -> void:
	var tool := SurfaceTool.new(); tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new(); rng.seed=9012
	const SEGMENTS := 240
	const BANDS := 90
	for band in BANDS:
		var inner := lerpf(540.0, 1250.0, float(band)/BANDS)
		var outer := lerpf(540.0, 1250.0, float(band+1)/BANDS)
		var shade := .35 + .045 * sin(float(band) * .31) + rng.randf_range(-.025,.025)
		var alpha := .43 + .06 * sin(float(band) * .19) + rng.randf_range(-.025,.025)
		var color := Color(shade*1.10,shade*.94,shade*.73,alpha)
		for i in SEGMENTS:
			var a := TAU*float(i)/SEGMENTS; var b := TAU*float(i+1)/SEGMENTS
			var p1:=Vector3(cos(a)*inner,0,sin(a)*inner); var p2:=Vector3(cos(a)*outer,0,sin(a)*outer)
			var p3:=Vector3(cos(b)*outer,0,sin(b)*outer); var p4:=Vector3(cos(b)*inner,0,sin(b)*inner)
			for vertex in [p1,p3,p2,p1,p4,p3]: tool.set_color(color); tool.set_normal(Vector3.UP); tool.add_vertex(vertex)
	var ring := MeshInstance3D.new(); ring.name="SaturnRingPlane3D"; ring.mesh=tool.commit()
	var mat := StandardMaterial3D.new(); mat.vertex_color_use_as_albedo=true; mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA; mat.cull_mode=BaseMaterial3D.CULL_DISABLED; mat.roughness=1.0; mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	ring.material_override=mat; ring.position=center; ring.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(ring)

func _build_ring_ice(center: Vector3) -> void:
	var mesh := SphereMesh.new(); mesh.radius=1; mesh.height=2; mesh.radial_segments=6; mesh.rings=3
	var material := StandardMaterial3D.new(); material.albedo_color=Color("a79c8c"); material.roughness=1.0; mesh.material=material
	var multi := MultiMesh.new(); multi.transform_format=MultiMesh.TRANSFORM_3D; multi.mesh=mesh; multi.instance_count=2800
	var random := RandomNumberGenerator.new(); random.seed=4042
	for i in multi.instance_count:
		var angle := random.randf_range(0,TAU); var radius := random.randf_range(550.0,1240.0)
		var at := center + Vector3(cos(angle)*radius,random.randf_range(-4.0,5.0),sin(angle)*radius)
		var path_radius := 650.0 + 55.0 * sin(3.0 * angle)
		if absf(radius-path_radius) < 24.0: at.y = minf(at.y, -9.0)
		var size := random.randf_range(.3,3.2)
		multi.set_instance_transform(i,Transform3D(Basis.from_euler(Vector3(random.randf(),random.randf(),random.randf())).scaled(Vector3(size,size*.5,size*1.2)),at))
	var field := MultiMeshInstance3D.new(); field.name="RingIceParticles3D"; field.multimesh=multi; field.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(field)

func _build_near_ring_debris(rock_mesh: Mesh) -> void:
	var random := RandomNumberGenerator.new(); random.seed = 58821
	var poses: Array[Transform3D] = []
	for i in range(360):
		var index := random.randi_range(0, track.points.size()-1)
		var pose: Transform3D = track.road_transform(index)
		var side := -1.0 if i % 2 == 0 else 1.0
		var at: Vector3 = track.points[index] + pose.basis.x * side * random.randf_range(65.0, 430.0)
		at.y = random.randf_range(-26.0, -7.0)
		var nearest: int = track.nearest_index(at)
		if Vector2(at.x-track.points[nearest].x, at.z-track.points[nearest].z).length() < 45.0: continue
		var size := random.randf_range(0.6, 6.0)
		poses.append(Transform3D(Basis.from_euler(Vector3(random.randf(),random.randf(),random.randf())).scaled(Vector3(size,size*random.randf_range(.4,1.0),size*random.randf_range(.55,1.2))),at))
	var multi := MultiMesh.new(); multi.transform_format=MultiMesh.TRANSFORM_3D; multi.mesh=rock_mesh; multi.instance_count=poses.size()
	for i in poses.size(): multi.set_instance_transform(i,poses[i])
	var field := MultiMeshInstance3D.new(); field.name="NearRingDebris"; field.multimesh=multi; field.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(field)

func _build_ring_shoulder_ice(rock_mesh: Mesh) -> void:
	var random := RandomNumberGenerator.new(); random.seed=7328
	var poses: Array[Transform3D]=[]
	for i in range(240):
		var index := random.randi_range(0,track.points.size()-1)
		if index > 115 and index < 380: continue
		var pose: Transform3D=track.road_transform(index)
		var side := -1.0 if i%2 == 0 else 1.0
		var size := random.randf_range(.35,1.9)
		var at: Vector3=track.points[index]+pose.basis.x*side*random.randf_range(12.5,24.0)
		var nearest: int=track.nearest_index(at)
		if Vector2(at.x-track.points[nearest].x,at.z-track.points[nearest].z).length()<11.0+size: continue
		at.y=track.points[index].y-random.randf_range(.3,1.6)
		poses.append(Transform3D(Basis.from_euler(Vector3(random.randf(),random.randf(),random.randf())).scaled(Vector3(size,size*.7,size*1.3)),at))
	var multi := MultiMesh.new(); multi.transform_format=MultiMesh.TRANSFORM_3D; multi.mesh=rock_mesh; multi.instance_count=poses.size()
	for i in poses.size(): multi.set_instance_transform(i,poses[i])
	var field := MultiMeshInstance3D.new(); field.name="RingShoulderIce"; field.multimesh=multi; field.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(field)

func _process(delta: float) -> void:
	super._process(delta)
	_update_orbital_traffic(delta)
	var planet := get_node_or_null("SaturnPlanet3D") as Node3D
	if is_instance_valid(planet): planet.rotate_y(delta * .0015)
	if is_instance_valid(assembly): assembly.cockpit_visible=cameras.cockpit_active
