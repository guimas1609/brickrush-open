extends Node3D

var white: MultiMeshInstance3D
var amber: MultiMeshInstance3D
var marker_positions := PackedVector3Array()

func setup(track: RacingTrack) -> void:
	name = "RioRunwayMarkers"
	var white_transforms: Array[Transform3D] = []
	var amber_transforms: Array[Transform3D] = []
	# 16 m spacing follows the circuit permanently; no markers follow a car.
	for index in range(0, track.points.size(), 4):
		var before: Vector3 = track.points[posmod(index - 2, track.points.size())]
		var after: Vector3 = track.points[posmod(index + 2, track.points.size())]
		# A gentle route bend is already useful guidance at night, so amber starts
		# before a full hairpin while straights remain white.
		var turning := absf((after - track.points[index]).normalized().cross((track.points[index] - before).normalized()).y) > .025
		for side: float in [-1.0, 1.0]:
			var frame: Transform3D = track.road_transform(index)
			var at: Vector3 = frame.origin + track.road_sides[index] * side * 7.25 + frame.basis.y * .028
			var transform := Transform3D(frame.basis, at)
			(amber_transforms if turning else white_transforms).append(transform)
			marker_positions.append(at)
	white = _make_markers("WhiteRunwayMarkers", white_transforms, Color("d8efff"), 2.2)
	amber = _make_markers("AmberRunwayMarkers", amber_transforms, Color("ffb13b"), 2.6)
	add_child(white)
	add_child(amber)
	set_night_enabled(false)

func _make_markers(label: String, transforms: Array[Transform3D], color: Color, energy: float) -> MultiMeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(.17, .025, .34)
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = mesh
	multimesh.instance_count = transforms.size()
	for i in range(transforms.size()): multimesh.set_instance_transform(i, transforms[i])
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = energy
	material.roughness = .22
	var node := MultiMeshInstance3D.new()
	node.name = label
	node.multimesh = multimesh
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node

func set_night_enabled(enabled: bool) -> void:
	visible = enabled
