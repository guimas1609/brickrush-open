extends "res://scripts/session.gd"

@export var look: EnvironmentLook = preload("res://resources/rainy_environment.tres")

var rain: GPUParticles3D
var intro_seconds: float = 0.0

func _init() -> void:
	# Reflection atlas resolution is a startup setting in Godot 4.
	ProjectSettings.set_setting("rendering/reflections/reflection_atlas/reflection_size",look.reflection_resolution)

func _ready() -> void:
	super._ready()
	if not _use_prototype_visuals():
		var old := car.get_node("CockpitInterior")
		car.remove_child(old)
		old.queue_free()
		car.add_child(preload("res://scripts/reference_cockpit.gd").new())
	cameras.eye_position = Vector3(0,0.30,0.20)
	cameras.cockpit.cull_mask = ((1 << 20)-1) & ~(1 << 8)
	cameras.cockpit.fov = 68
	cameras.cockpit_active = true
	cameras.cockpit.make_current()
	_set_wet(track)
	# Flat trees belong to the lightweight scene; avoid overlapping them with
	# the close 3D forest in the reference scene.
	for old_trees: Node in track.find_children("TreeCanopies","MultiMeshInstance3D",true,false):
		old_trees.hide()
	preload("res://scripts/reference_scenery.gd").build(self,track)
	_lighting()
	_make_rain()
	var driving_effects := preload("res://scripts/driving_effects.gd").new()
	driving_effects.name = "DrivingEffects"
	driving_effects.car = car
	driving_effects.cameras = cameras
	add_child(driving_effects)
	for child: Node in get_children():
		if child.get_script() == preload("res://scripts/engine_sound.gd"):
			if _use_rain_ambience():
				child.add_rain_ambience()
			child.add_v12_profile()

func _use_rain_ambience() -> bool:
	return true

func _build_environment() -> void:
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	var sky := Sky.new()
	var panorama := PanoramaSkyMaterial.new()
	panorama.panorama = preload("res://assets/textures/overcast_sky.hdr")
	sky.sky_material = panorama
	environment.sky = sky
	environment.background_mode = Environment.BG_SKY
	environment.background_energy_multiplier = look.sky_energy
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_energy = look.ambient_energy
	environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	environment.tonemap_exposure = look.exposure
	environment.adjustment_enabled = true
	environment.adjustment_contrast = 1.03
	environment.adjustment_saturation = 0.94
	environment.fog_enabled = true
	environment.fog_density = look.fog_density
	environment.fog_light_color = Color("6e7d86")
	environment.fog_sky_affect = 0.1
	if RenderingServer.get_current_rendering_method() == "forward_plus":
		environment.ssr_enabled = true
		environment.ssr_max_steps = look.ssr_steps
		environment.ssao_enabled = true
		environment.ssao_radius = 0.38
		environment.ssao_intensity = 0.85
		environment.glow_enabled = true
		environment.glow_intensity = 0.35
		environment.volumetric_fog_enabled = true
		environment.volumetric_fog_density = look.volumetric_density
		environment.volumetric_fog_albedo = Color("87939b")
	world.environment = environment
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48,-35,0)
	sun.light_energy = look.sun_energy
	sun.light_color = Color("b3c4cf")
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = look.shadow_distance
	sun.light_angular_distance = 4.0
	sun.shadow_bias = 0.035
	sun.shadow_normal_bias = 0.35
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_blend_splits = true
	sun.directional_shadow_split_1 = 0.12
	sun.directional_shadow_split_2 = 0.30
	sun.directional_shadow_split_3 = 0.65
	add_child(sun)

func _set_wet(node: Node) -> void:
	if node is MeshInstance3D and node.material_override is ShaderMaterial:
		node.material_override.set_shader_parameter("wetness",0.95)
	for child: Node in node.get_children():
		_set_wet(child)

func _lighting() -> void:
	var rig := preload("res://scripts/environment_lighting.gd").new()
	rig.name = "EnvironmentLighting"
	rig.car = car
	rig.track = track
	rig.look = look
	add_child(rig)

func _make_rain() -> void:
	if DisplayServer.get_name() == "headless":
		return
	rain = GPUParticles3D.new()
	rain.amount = 1600
	rain.lifetime = 1.2
	rain.local_coords = false
	rain.visibility_aabb = AABB(Vector3(-15,-10,-20),Vector3(30,25,40))
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = Vector3(10,5,16)
	process.direction = Vector3(0.03,-1,0.06)
	process.spread = 2
	process.initial_velocity_min = 14
	process.initial_velocity_max = 20
	process.gravity = Vector3(0,-8,0)
	rain.process_material = process
	var streak := QuadMesh.new()
	streak.size = Vector2(0.005,0.22)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(0.65,0.73,0.8,0.22)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	streak.material = material
	rain.draw_pass_1 = streak
	rain.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(rain)

func _build_hud() -> void:
	var canvas := CanvasLayer.new()
	add_child(canvas)
	preload("res://scripts/track_record_strip.gd").attach(self, track)
	hud = Label.new()
	hud.position = Vector2(22,22)
	hud.add_theme_font_size_override("font_size",17)
	canvas.add_child(hud)
	message = Label.new()
	message.position = Vector2(22,677)
	message.add_theme_font_size_override("font_size",15)
	canvas.add_child(message)

func _process(delta: float) -> void:
	super._process(delta)
	intro_seconds += delta
	hud.text = "TREINO LIVRE   /   VOLTA %d   /   %.2f s" % [lap,elapsed]
	hud.visible = not cameras.cockpit_active or get_tree().paused
	message.visible = intro_seconds < 10 or get_tree().paused
	message.position.y = 650 if get_tree().paused else 677
	if get_tree().paused:
		message.text += "\nÁudio V12: monsteruno / Freesound 67893 — CC Sampling+ 1.0 (trechos editados)"
	if is_instance_valid(rain):
		rain.position = car.position+Vector3(0,6,0)

func _exit_tree() -> void:
	BrickAssembly.materials.clear()
