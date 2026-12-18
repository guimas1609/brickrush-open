@tool
class_name CircuitArt
extends RefCounted

static func surface(kind: int) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = preload("res://assets/shaders/circuit_surface.gdshader")
	material.set_shader_parameter("surface_kind", kind)
	if kind == 0:
		material.set_shader_parameter("asphalt_albedo", preload("res://assets/textures/asphalt_diff.jpg"))
		material.set_shader_parameter("asphalt_normal", preload("res://assets/textures/asphalt_normal.jpg"))
	return material

static func scenery(root: Node3D, points: PackedVector3Array, road_width: float, include_landmarks := true, safe_tree_clearance := false) -> void:
	var fence_tool := SurfaceTool.new()
	fence_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var metal := RacingGeometry.material(Color("727b7a"))
	metal.metallic = 0.65
	metal.roughness = 0.65
	var posts: Array[Transform3D] = []
	for i: int in range(points.size()):
		var j := (i + 1) % points.size()
		var tangent := (points[j] - points[(i - 1 + points.size()) % points.size()]).normalized()
		var next_tangent := (points[(j + 1) % points.size()] - points[i]).normalized()
		for sign_value: float in [-1.0, 1.0]:
			var a := points[i] + tangent.cross(Vector3.UP) * (road_width * 0.5 + 6.5) * sign_value
			var b := points[j] + next_tangent.cross(Vector3.UP) * (road_width * 0.5 + 6.5) * sign_value
			var span := a.distance_to(b)
			var normal := (b - a).cross(Vector3.UP).normalized()
			var vertices: Array[Vector3] = [a + Vector3.UP, b + Vector3.UP, b + Vector3.UP * 3.5, a + Vector3.UP, b + Vector3.UP * 3.5, a + Vector3.UP * 3.5]
			var uvs: Array[Vector2] = [Vector2(0, 0), Vector2(span, 0), Vector2(span, 2.5), Vector2(0, 0), Vector2(span, 2.5), Vector2(0, 2.5)]
			for k: int in range(6):
				fence_tool.set_uv(uvs[k])
				fence_tool.set_normal(normal)
				fence_tool.add_vertex(vertices[k])
			posts.append(Transform3D(Basis.IDENTITY, a + Vector3.UP * 1.8))
	var fence := MeshInstance3D.new()
	fence.name = "SafetyMesh"
	fence.mesh = fence_tool.commit()
	var fence_material := ShaderMaterial.new()
	fence_material.shader = preload("res://assets/shaders/chainlink.gdshader")
	fence.material_override = fence_material
	root.add_child(fence)
	var post_mesh := CylinderMesh.new()
	post_mesh.top_radius = 0.035
	post_mesh.bottom_radius = 0.045
	post_mesh.height = 3.6
	post_mesh.radial_segments = 6
	_batch(root, "FencePosts", post_mesh, metal, posts)
	_trees(root, points, safe_tree_clearance)
	if include_landmarks:
		_paddock(root)
		_signage(root)

static func _batch(root: Node3D, label: String, mesh: Mesh, material: Material, transforms: Array[Transform3D]) -> MultiMeshInstance3D:
	var batch := MultiMeshInstance3D.new()
	batch.name = label
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = mesh
	multi.instance_count = transforms.size()
	for i: int in range(transforms.size()):
		multi.set_instance_transform(i, transforms[i])
	batch.multimesh = multi
	batch.material_override = material
	root.add_child(batch)
	return batch

static func _trees(root: Node3D, points: PackedVector3Array, safe_clearance := false) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 28417
	var leaves: Array[Transform3D] = []
	var attempts := 0
	var max_attempts := 720 if safe_clearance else 180
	while leaves.size() < 180 and attempts < max_attempts:
		attempts += 1
		var index := random.randi_range(0, points.size() - 1)
		var outward := Vector3(points[index].x, 0, points[index].z * 0.5).normalized()
		var at := points[index] + outward * random.randf_range(19.0, 45.0)
		if at.x < -60 and absf(at.z) < 70:
			continue
		if safe_clearance:
			var near_section := false
			for segment in points.size():
				var a := Vector2(points[segment].x, points[segment].z)
				var b_point := points[(segment + 1) % points.size()]
				var b := Vector2(b_point.x, b_point.z)
				if Geometry2D.get_closest_point_to_segment(Vector2(at.x, at.z), a, b).distance_to(Vector2(at.x, at.z)) < 22.0:
					near_section = true
					break
			if near_section: continue
		var height := random.randf_range(6.5, 13.0)
		var basis := Basis.IDENTITY.scaled(Vector3(height, height, 1))
		leaves.append(Transform3D(basis, at + Vector3.UP * height * 0.46))
	var leaf_material := StandardMaterial3D.new()
	leaf_material.albedo_texture = preload("res://assets/textures/tree_baked.png")
	leaf_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	leaf_material.alpha_scissor_threshold = 0.25
	leaf_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	leaf_material.roughness = 1.0
	leaf_material.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	leaf_material.billboard_keep_scale = true
	leaf_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var leaf_mesh := QuadMesh.new()
	leaf_mesh.size = Vector2.ONE
	_batch(root, "TreeCanopies", leaf_mesh, leaf_material, leaves)

static func _paddock(root: Node3D) -> void:
	var building := RacingGeometry.box(root, Vector3(12, 4.5, 90), Vector3(-72, 2.25, 0), Color("aaa99f"))
	building.material_override = surface(3)
	RacingGeometry.box(root, Vector3(13, 0.25, 92), Vector3(-72, 4.6, 0), Color("6a7375"))
	for z: int in range(-40, 41, 10):
		RacingGeometry.box(root, Vector3(0.08, 2.8, 7.8), Vector3(-65.94, 1.4, z), Color("323b3d"))
		for y: float in [0.6, 1.2, 1.8, 2.4]:
			RacingGeometry.box(root, Vector3(0.10, 0.025, 7.8), Vector3(-65.88, y, z), Color("677173"))
		RacingGeometry.box(root, Vector3(0.1, 0.75, 7.8), Vector3(-65.9, 3.65, z), Color("536970"))
	for z: float in [-90.0, 85.0]:
		for row: int in range(5):
			RacingGeometry.box(root, Vector3(14, 0.35, 1.3), Vector3(-70 - row * 1.2, 0.6 + row * 0.5, z), Color("787f7d"))

static func _signage(root: Node3D) -> void:
	for x: float in [-51.5, -34.5]:
		RacingGeometry.box(root, Vector3(0.28, 6, 0.28), Vector3(x, 3, -52), Color("737b78"))
	RacingGeometry.box(root, Vector3(17.4, 1.2, 0.4), Vector3(-43, 5.8, -52), Color("26393e"))
	var title := Label3D.new()
	title.text = "BRICK RUSH   /   TEST CIRCUIT"
	title.font_size = 52
	title.pixel_size = 0.009
	title.position = Vector3(-43, 5.8, -51.76)
	title.modulate = Color("e1e1d0")
	root.add_child(title)
	for pair: Array in [[150, -65.0], [100, -85.0], [50, -103.0]]:
		var label := Label3D.new()
		label.text = str(pair[0])
		label.font_size = 64
		label.pixel_size = 0.014
		label.position = Vector3(-51.8, 1.9, pair[1])
		root.add_child(label)
