class_name BrickAssembly
extends Node3D

var batches: Dictionary = {}
static var rounded_mesh: ArrayMesh
static var stud_mesh: CylinderMesh
static var materials: Dictionary = {}

static func plastic(color: Color) -> StandardMaterial3D:
	var key := color.to_html()
	if not materials.has(key):
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.roughness = 0.42
		material.metallic_specular = 0.5
		material.clearcoat_enabled = true
		material.clearcoat = 0.16
		material.clearcoat_roughness = 0.12
		material.normal_enabled = false
		material.normal_texture = preload("res://assets/textures/water_beads_normal.png")
		material.normal_scale = 0.4
		materials[key] = material
	return materials[key]

static func _rounded_cube() -> ArrayMesh:
	if rounded_mesh:
		return rounded_mesh
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var coordinates: Array[float] = [-0.5, -0.44, 0.44, 0.5]
	for axis: int in range(3):
		for sign_value: float in [-1.0, 1.0]:
			for u: int in range(3):
				for v: int in range(3):
					var corners: Array[Vector2i] = [Vector2i(u,v), Vector2i(u+1,v), Vector2i(u+1,v+1), Vector2i(u,v), Vector2i(u+1,v+1), Vector2i(u,v+1)]
					if sign_value > 0:
						corners.reverse()
					for corner: Vector2i in corners:
						var p := Vector3.ZERO
						p[axis] = sign_value * 0.5
						p[(axis + 1) % 3] = coordinates[corner.x]
						p[(axis + 2) % 3] = coordinates[corner.y]
						var inner := p.clamp(Vector3.ONE * -0.44, Vector3.ONE * 0.44)
						var normal := (p - inner).normalized()
						tool.set_normal(normal)
						tool.set_uv(Vector2(p[(axis+1)%3],p[(axis+2)%3])+Vector2(0.5,0.5))
						tool.add_vertex(inner + normal * 0.06)
	tool.generate_tangents()
	rounded_mesh = tool.commit()
	return rounded_mesh

func brick(at: Vector3, size: Vector3, color: Color, studs: bool = true, basis: Basis = Basis.IDENTITY) -> void:
	_add("brick_" + color.to_html(), _rounded_cube(), plastic(color), Transform3D(basis.scaled_local(size), at))
	if studs:
		if not stud_mesh:
			stud_mesh = CylinderMesh.new()
			stud_mesh.top_radius = 0.024
			stud_mesh.bottom_radius = 0.025
			stud_mesh.height = 0.013
			stud_mesh.radial_segments = 12
		var nx := maxi(1, int(round(size.x / 0.08)))
		var nz := maxi(1, int(round(size.z / 0.08)))
		for x: int in range(nx):
			for z: int in range(nz):
				var offset := Vector3((float(x) - float(nx-1)*0.5)*0.08, size.y*0.5+0.006, (float(z)-float(nz-1)*0.5)*0.08)
				_add("stud_" + color.to_html(), stud_mesh, plastic(color), Transform3D(basis, at + basis * offset))

func _add(key: String, mesh: Mesh, material: Material, pose: Transform3D) -> void:
	if not batches.has(key):
		batches[key] = {"mesh": mesh, "material": material, "poses": []}
	batches[key].poses.append(pose)

func finish() -> void:
	for key: String in batches:
		var data: Dictionary = batches[key]
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = data.mesh
		multi.instance_count = data.poses.size()
		for i: int in range(data.poses.size()):
			multi.set_instance_transform(i, data.poses[i])
		var node := MultiMeshInstance3D.new()
		node.multimesh = multi
		node.material_override = data.material
		(data.material as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_BACK
		add_child(node)
	batches.clear()
