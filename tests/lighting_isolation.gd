extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func settle(count: int = 35) -> void:
	for i: int in range(count):
		await process_frame

func run() -> void:
	root.size = Vector2i(1600, 900)
	var session: Node3D = load("res://scenes/wet_track_lab.tscn").instantiate()
	root.add_child(session)
	session.start_session("P16.1", false)
	session.car.driver.automated = true
	session.ai.set_physics_process(false)
	await settle(120)
	session.car.freeze = true
	session.opponent.freeze = true
	session.cameras.set_view(1)
	var env: Environment = session.find_children("*", "WorldEnvironment", false, false)[0].environment
	var rig: Node3D = session.get_node("EnvironmentLighting")
	rig.set_process(false)
	var probes := rig.find_children("*", "ReflectionProbe", false, false)
	var lights := session.find_children("*", "Light3D", true, false)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/lighting_isolation"))
	var source: String = session.refined_material.shader.code
	var variants: Array[String] = ["baseline", "no_ssr", "no_probes", "no_shadows", "sky_only", "no_box", "no_probe_energy", "no_light_specular", "flat_normals", "flat_roughness", "flat_both", "unshaded", "flat_surface", "roughness_map", "roughness_stable", "albedo_map"]
	if "--maps" in OS.get_cmdline_user_args():
		variants = ["roughness_map", "roughness_stable", "albedo_map"]
	for variant: String in variants:
		var diagnostic: ShaderMaterial = session.refined_material.duplicate()
		var shader := Shader.new()
		var injection := ""
		if variant in ["flat_normals", "flat_both"]:
			injection += "NORMAL_MAP = vec3(0.5, 0.5, 1.0); NORMAL_MAP_DEPTH = 1.0;\n"
		if variant in ["flat_roughness", "flat_both"]:
			injection += "ROUGHNESS = 0.25;\n"
		if variant == "unshaded":
			injection += "EMISSION = ALBEDO; ALBEDO = vec3(0.0); SPECULAR = 0.0;\n"
		if variant in ["roughness_map", "roughness_stable"]:
			injection += "ALBEDO = vec3(ROUGHNESS);\n"
		shader.code = source.substr(0, source.rfind("}")) + injection + "}\n"
		if variant in ["roughness_map", "roughness_stable", "albedo_map"]:
			shader.code = shader.code.replace("render_mode cull_disabled;", "render_mode cull_disabled, unshaded;")
		diagnostic.shader = shader
		diagnostic.set_shader_parameter("stable_reflections", variant == "roughness_stable")
		session.asphalt.material_override = diagnostic
		for light: Light3D in lights:
			light.light_specular = 0.0 if variant == "no_light_specular" else 1.0
		for probe: ReflectionProbe in probes:
			probe.box_projection = variant != "no_box"
			probe.intensity = 0.0 if variant == "no_probe_energy" else 1.0
			probe.ambient_mode = ReflectionProbe.AMBIENT_DISABLED if variant == "no_probe_energy" else ReflectionProbe.AMBIENT_ENVIRONMENT
		if variant == "flat_surface":
			var material := StandardMaterial3D.new()
			material.albedo_color = Color(0.06, 0.065, 0.07)
			material.roughness = 0.25
			session.asphalt.material_override = material
		env.ssr_enabled = variant not in ["no_ssr", "sky_only"]
		for probe: ReflectionProbe in probes:
			probe.visible = variant not in ["no_probes", "sky_only"]
		for light: Light3D in lights:
			if not light.has_meta("original_shadow"):
				light.set_meta("original_shadow", light.shadow_enabled)
			light.shadow_enabled = light.get_meta("original_shadow") and variant != "no_shadows"
		await settle()
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://build/lighting_isolation/" + variant + ".png")
		print("ISOLATION ", variant)
	session.queue_free()
	await settle(5)
	quit()
