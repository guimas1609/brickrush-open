extends Node3D

# Fixed side fixtures. Their world positions are derived once from the track,
# so a player can drive past them like real roadside lights.
var track
var energy := 0.0
var night := false
var fixtures: Array[OmniLight3D] = []
var fixture_positions := PackedVector3Array()
const POINT_STEP := 18

func setup(source_track, lamp_energy: float, is_night: bool) -> void:
	track = source_track
	energy = lamp_energy
	night = is_night
	var warm := _emissive_material(Color("ffd09a"), 3.4)
	var cool := _emissive_material(Color("9dc9ff"), 2.8)
	for index in range(0, track.points.size(), 10 if night else POINT_STEP):
		for side: float in [-1.0, 1.0]:
			var frame: Transform3D = track.road_transform(index)
			var origin: Vector3 = frame.origin + track.road_sides[index] * side * (track.road_width * .5 + .95) + frame.basis.y * 2.25
			var light := OmniLight3D.new()
			light.name = "FixedLateralLight%02d" % (fixtures.size() + 1)
			light.light_color = Color("ffd09a") if (fixtures.size() / 2) % 3 else Color("9dc9ff")
			light.light_energy = energy
			light.omni_range = 24.0 if night else 18.0
			light.omni_attenuation = 1.25 if night else 1.5
			light.shadow_enabled = false
			light.position = origin
			add_child(light)
			fixtures.append(light)
			fixture_positions.append(origin)
			_build_fixture(origin, warm if light.light_color == Color("ffd09a") else cool)

func _emissive_material(color: Color, intensity: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = intensity
	material.roughness = .28
	return material

func _build_fixture(at: Vector3, material: StandardMaterial3D) -> void:
	var housing := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(.20, .10, .16)
	housing.mesh = mesh
	housing.material_override = material
	housing.position = at
	housing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(housing)
