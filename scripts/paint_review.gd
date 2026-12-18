extends RefCounted

var records: Array[Dictionary] = []
var probes: Array[ReflectionProbe] = []
var origins: Array[Vector3] = []

func remember(object: Object, revised: Dictionary) -> void:
	var original := {}
	for property: String in revised:
		original[property] = object.get(property)
	records.append({"object": object, "original": original, "revised": revised})

func configure(session: Node3D) -> void:
	# Recover only the earlier light balance. Do not undo stable puddle noise,
	# receiver layers, shadow bias fixes or the existing SSR configuration.
	for record: Dictionary in session.lighting_pass.records:
		var selected: Array[String] = []
		if record.object is Environment:
			selected.assign(["tonemap_exposure", "background_energy_multiplier", "ambient_light_energy", "adjustment_contrast"])
		elif record.object is DirectionalLight3D:
			selected.assign(["light_energy", "light_specular", "light_angular_distance"])
		elif record.object is SpotLight3D:
			selected.assign(["light_energy", "light_color", "light_size"])
		var values := {}
		for property: String in selected:
			values[property] = record.previous[property]
		if not values.is_empty():
			remember(record.object, values)
	for assembly: PrototypeAssembly in [session.assembly, session.opponent_assembly]:
		for material: StandardMaterial3D in assembly.model.materials.values():
			if material.albedo_color == assembly.identity.primary:
				remember(material, {"roughness": 0.23, "clearcoat_enabled": true,
					"clearcoat": 0.55, "clearcoat_roughness": 0.12, "metallic": 0.0})
			elif material.albedo_color == assembly.identity.accent:
				var metal: bool = assembly.identity.accent_metallic > 0.5
				remember(material, {"roughness": 0.23 if metal else 0.38,
					"clearcoat_enabled": true, "clearcoat": 0.25,
					"clearcoat_roughness": 0.16 if metal else 0.23})
	for probe: ReflectionProbe in session.lighting_pass.probes:
		probes.append(probe)
		origins.append(probe.position)
		remember(probe, {"intensity": 1.10})

func apply(enabled: bool) -> void:
	for record: Dictionary in records:
		var values: Dictionary = record.revised if enabled else record.original
		for property: String in values:
			record.object.set(property, values[property])
	# Reuse static 256px scenery-only probes; no new captures per frame.
	for i: int in range(probes.size()):
		probes[i].position = origins[i] + Vector3(0, 0.002 if enabled else 0, 0)
