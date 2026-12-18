extends Node3D

const MAX_NEAR_CHUNKS := 4
const CHUNK_SIZE := 4
var session: Node3D
var content: Node3D
var enabled: bool = true
var previous: Array[Dictionary] = []
var chunks: Array[Dictionary] = []
var tree_sites: Array[Vector3] = []
var small_sites: Array[Vector3] = []
var near_mesh: ArrayMesh
var forest_mesh: ArrayMesh
var distant_mesh: QuadMesh
var distant_material: StandardMaterial3D
var elapsed: float = 1.0
var fog_before: Dictionary
var box_groups: Dictionary = {}
var tree_height_range := Vector2(INF, 0)
var lod_distance_scale := 1.0
var near_chunk_limit := MAX_NEAR_CHUNKS

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	content = Node3D.new()
	content.name = "SceneryPass"
	add_child(content)
	for node: Node in session.find_children("DetailedTrees*", "MultiMeshInstance3D", true, false):
		remember(node)
	for node: Node in session.find_children("Spectator*", "MultiMeshInstance3D", true, false):
		remember(node)
	near_mesh = tree_mesh("medium", false)
	forest_mesh = tree_mesh("forest", true)
	distant_mesh = QuadMesh.new()
	distant_mesh.size = Vector2(4.1, 4.6)
	distant_material = StandardMaterial3D.new()
	var image := preload("res://assets/textures/tree_baked.png").get_image()
	if image.is_compressed():
		image.decompress()
	image.generate_mipmaps()
	distant_material.albedo_texture = ImageTexture.create_from_image(image)
	distant_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	distant_material.alpha_scissor_threshold = 0.32
	distant_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	distant_material.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	distant_material.billboard_keep_scale = true
	distant_material.vertex_color_use_as_albedo = true
	distant_material.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	distant_material.roughness = 1.0
	build_forest()
	build_crowd()
	build_track_details()
	var environment: Environment = session.find_children("*", "WorldEnvironment", false, false)[0].environment
	fog_before = {"fog_density": environment.fog_density, "fog_aerial_perspective": environment.fog_aerial_perspective}
	set_enabled(true)

func remember(node: Node3D) -> void:
	previous.append({"node": node, "visible": node.visible, "processing": node.is_processing()})

func tree_mesh(level: String, simple: bool) -> ArrayMesh:
	var source: ArrayMesh = preload("res://assets/models/tree_medium.res") if level == "medium" else preload("res://assets/models/tree_forest.res")
	var result: ArrayMesh = source.duplicate()
	for i: int in range(result.get_surface_count()):
		var material: StandardMaterial3D = source.surface_get_material(i).duplicate()
		material.vertex_color_use_as_albedo = true
		material.roughness = 0.96
		if simple:
			material.normal_enabled = false
			material.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
		result.surface_set_material(i, material)
	return result

func batch(label: String, mesh: Mesh, material: Material, poses: Array[Transform3D], colors: Array[Color], captured: bool = true) -> MultiMeshInstance3D:
	var node := MultiMeshInstance3D.new()
	node.name = label
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	multi.mesh = mesh
	multi.instance_count = poses.size()
	for i: int in range(poses.size()):
		multi.set_instance_transform(i, poses[i])
		multi.set_instance_color(i, colors[i] if not colors.is_empty() else Color.WHITE)
	node.multimesh = multi
	node.material_override = material
	node.layers = 1 | ((1 << 9) if captured else 0)
	content.add_child(node)
	return node

func road_distance(point: Vector3) -> float:
	var best := INF
	var p := Vector2(point.x, point.z)
	for i: int in range(session.track.points.size()):
		var a: Vector3 = session.track.points[i]
		var b: Vector3 = session.track.points[(i + 1) % session.track.points.size()]
		best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, Vector2(a.x, a.z), Vector2(b.x, b.z))))
	return best

func protected_site(point: Vector3) -> bool:
	# Keep existing pit buildings, grandstands and their access clear.
	return point.x < -56.0 and absf(point.z) < 99.0

func build_forest() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4162026
	var cells := {}
	var small_poses: Array[Transform3D] = []
	var small_colors: Array[Color] = []
	for index: int in range(0, session.track.points.size(), 3):
		var point: Vector3 = session.track.points[index]
		var tangent: Vector3 = (session.track.points[(index + 1) % session.track.points.size()] - point).normalized()
		var outward := tangent.cross(Vector3.UP)
		for side: float in [-1.0, 1.0]:
			for layer: int in range(3):
				if layer == 2 and rng.randf() > 0.45:
					continue
				var at := point + tangent * rng.randf_range(-4.5, 4.5) + outward * side * rng.randf_range(19.0 + layer * 7.0, 24.0 + layer * 8.0)
				if protected_site(at) or road_distance(at) < 17.5:
					continue
				var height := rng.randf_range(7.5, 15.0)
				tree_height_range.x = minf(tree_height_range.x, height)
				tree_height_range.y = maxf(tree_height_range.y, height)
				var scale := height / 4.548156
				var basis := Basis(Vector3.UP, rng.randf_range(0, TAU)).scaled(Vector3(scale * rng.randf_range(0.78, 1.08), scale, scale * rng.randf_range(0.80, 1.10)))
				at.y = 0.024104 * scale
				var pose := Transform3D(basis, at)
				var color := Color(rng.randf_range(0.78, 0.98), rng.randf_range(0.87, 1.0), rng.randf_range(0.76, 0.94))
				var key := Vector2i(floori(at.x / 22.0), floori(at.z / 22.0))
				if not cells.has(key):
					cells[key] = []
				cells[key].append({"pose": pose, "color": color})
				tree_sites.append(at)
			for i: int in range(3):
				var at := point + tangent * rng.randf_range(-5.5, 5.5) + outward * side * rng.randf_range(14.7, 18.3)
				if protected_site(at) or road_distance(at) < 14.2:
					continue
				var scale := rng.randf_range(0.28, 0.65)
				var pose := Transform3D(Basis.IDENTITY.scaled(Vector3(scale * 1.25, scale, scale)), at + Vector3.UP * scale * 2.2)
				small_poses.append(pose)
				small_colors.append(Color(0.64 + rng.randf() * 0.16, 0.78 + rng.randf() * 0.16, 0.64 + rng.randf() * 0.12))
				small_sites.append(at)
	for key: Vector2i in cells:
		var entries: Array = cells[key]
		for start: int in range(0, entries.size(), CHUNK_SIZE):
			var poses: Array[Transform3D] = []
			var impostors: Array[Transform3D] = []
			var colors: Array[Color] = []
			var center := Vector3.ZERO
			for item: Dictionary in entries.slice(start, mini(start + CHUNK_SIZE, entries.size())):
				var pose: Transform3D = item.pose
				poses.append(pose)
				impostors.append(Transform3D(pose.basis, pose.origin + pose.basis * Vector3(0, 2.2, 0)))
				colors.append(item.color)
				center += pose.origin
			var trees := batch("ForestChunk", forest_mesh, null, poses, colors)
			var distant := batch("ForestImpostor", distant_mesh, distant_material, impostors, colors, false)
			distant.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			distant.visibility_range_end = 220
			chunks.append({"trees": trees, "distant": distant, "center": center / poses.size(), "lod": 1})
	for start: int in range(0, small_poses.size(), 16):
		var node := batch("Understory", distant_mesh, distant_material, small_poses.slice(start, start + 16), small_colors.slice(start, start + 16), false)
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.visibility_range_end = 65
		node.visibility_range_end_margin = 6
	build_lods()

func viewers() -> Array[RacingCar]:
	var result: Array[RacingCar] = [session.car]
	if session.local_players:
		result.append(session.opponent)
	return result

func build_lods() -> void:
	var selected: Array[MultiMeshInstance3D] = []
	var eyes := viewers()
	for viewer: RacingCar in eyes:
		var ranked: Array = chunks.duplicate()
		ranked.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return viewer.position.distance_to(a.center) - (5 if a.lod == 0 else 0) < viewer.position.distance_to(b.center) - (5 if b.lod == 0 else 0))
		var quota := maxi(1,near_chunk_limit/2) if eyes.size() > 1 else near_chunk_limit
		var count := 0
		for chunk: Dictionary in ranked:
			if viewer.position.distance_to(chunk.center) > (30.0 if chunk.lod == 0 else 25.0)*lod_distance_scale:
				continue
			if not selected.has(chunk.trees) and selected.size() < near_chunk_limit:
				selected.append(chunk.trees)
			count += 1
			if count >= quota:
				break
	for chunk: Dictionary in chunks:
		var distance := INF
		for viewer: RacingCar in eyes:
			distance = minf(distance, viewer.position.distance_to(chunk.center))
		var detailed := selected.has(chunk.trees)
		var medium := distance < (65.0 if chunk.lod <= 1 else 57.0)*lod_distance_scale
		chunk.lod = 0 if detailed else (1 if medium else 2)
		chunk.trees.visible = medium or detailed
		chunk.distant.visible = not chunk.trees.visible
		chunk.trees.multimesh.mesh = near_mesh if detailed else forest_mesh
		chunk.trees.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if detailed else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func build_crowd() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 99164
	var palette: Array[Color] = [Color("384a59"), Color("66736c"), Color("965b39"), Color("536c85"), Color("a09a88"), Color("633d46")]
	var bodies: Array[Transform3D] = []
	var heads: Array[Transform3D] = []
	var body_colors: Array[Color] = []
	var head_colors: Array[Color] = []
	var body_mesh: Mesh
	var head_mesh: Mesh
	for record: Dictionary in previous:
		var node := record.node as MultiMeshInstance3D
		if not node.name.begins_with("Spectator"):
			continue
		var is_head := node.name.begins_with("SpectatorHeads")
		for i: int in range(node.multimesh.instance_count):
			var pose: Transform3D = node.global_transform * node.multimesh.get_instance_transform(i)
			if is_head:
				heads.append(pose)
				head_colors.append(Color("aa8973").lerp(Color("624a3c"), rng.randf()))
			else:
				bodies.append(pose)
				body_colors.append(palette[rng.randi_range(0, palette.size() - 1)])
		if is_head:
			head_mesh = node.multimesh.mesh
		else:
			body_mesh = node.multimesh.mesh
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 1.0
	if body_mesh:
		batch("CrowdCoats", body_mesh, material, bodies, body_colors)
	if head_mesh:
		batch("CrowdHeads", head_mesh, material, heads, head_colors)

func box(group: String, at: Vector3, size: Vector3, basis: Basis = Basis.IDENTITY) -> void:
	if not box_groups.has(group):
		box_groups[group] = []
	box_groups[group].append(Transform3D(basis.scaled(size), at))

func beam(a: Vector3, b: Vector3, width: float) -> void:
	box("Steel", (a + b) * 0.5, Vector3(width, a.distance_to(b), width), Basis(Quaternion(Vector3.UP, (b - a).normalized())))

func build_track_details() -> void:
	for section: int in range(3):
		var z := -42.0 - section * 15.0
		for end: float in [-6.4, 6.4]:
			beam(Vector3(-58.6, 1.0, z + end), Vector3(-65.7, 4.3, z + end), 0.07)
			beam(Vector3(-58.6, 4.3, z + end), Vector3(-65.7, 1.0, z + end), 0.07)
		for y: float in [1.0, 1.55]:
			beam(Vector3(-58.2, y, z - 7.1), Vector3(-58.2, y, z + 7.1), 0.045)
	for i: int in range(0, session.track.points.size(), 12):
		var point: Vector3 = session.track.points[i]
		var tangent: Vector3 = (session.track.points[(i + 1) % session.track.points.size()] - point).normalized()
		var side := -1.0 if (i / 12) % 2 == 0 else 1.0
		var outward := tangent.cross(Vector3.UP) * side
		var normal := -outward
		var basis := Basis.looking_at(-normal)
		var at := point + outward * 11.68 + Vector3.UP * 0.70
		box("Banner", at, Vector3(6.0, 0.65, 0.035), basis)
		box("Gold", at + Vector3.UP * 0.28 + normal * 0.023, Vector3(6.0, 0.035, 0.01), basis)
		var label := Label3D.new()
		label.name = "CircuitIdentity"
		label.text = session.prototype_identity.prototype_name + "  /  " + session.opponent_assembly.identity.prototype_name
		label.font_size = 42
		label.pixel_size = 0.007
		label.outline_size = 0
		label.modulate = Color("d4d8d4")
		label.position = at + normal * 0.03
		label.basis = basis
		label.layers = 1 | (1 << 9)
		label.visibility_range_end = 100
		content.add_child(label)
	for index: int in [8, 48, 80, 120]:
		var point: Vector3 = session.track.points[index]
		var tangent: Vector3 = (session.track.points[(index + 1) % session.track.points.size()] - point).normalized()
		var at := point + tangent.cross(Vector3.UP) * 17.5
		if protected_site(at) or road_distance(at) < 16:
			continue
		box("Marshal", at + Vector3.UP * 0.45, Vector3(2.4, 0.9, 1.8))
		box("Roof", at + Vector3.UP * 2.65, Vector3(2.9, 0.12, 2.2))
		for x: float in [-1.0, 1.0]:
			for z: float in [-0.7, 0.7]:
				box("Steel", at + Vector3(x, 1.65, z), Vector3(0.07, 1.95, 0.07))
	var colors := {"Steel": Color("71817e"), "Banner": Color("273b44"), "Gold": Color("ae8e48"), "Marshal": Color("b55b2b"), "Roof": Color("42594c")}
	for key: String in box_groups:
		var poses: Array[Transform3D] = []
		poses.assign(box_groups[key])
		var mesh := BoxMesh.new()
		mesh.size = Vector3.ONE
		var material := RacingGeometry.material(colors[key])
		material.metallic = 0.35 if key == "Steel" else 0.0
		var node := batch(key + "Details", mesh, material, poses, [])
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func set_enabled(value: bool) -> void:
	enabled = value
	content.visible = enabled
	set_process(enabled)
	for record: Dictionary in previous:
		record.node.visible = false if enabled else record.visible
		record.node.set_process(false if enabled else record.processing)
	var environment: Environment = session.find_children("*", "WorldEnvironment", false, false)[0].environment
	environment.fog_density = 0.0018 if enabled else fog_before.fog_density
	environment.fog_aerial_perspective = 0.15 if enabled else fog_before.fog_aerial_perspective
	if enabled:
		build_lods()

func _process(delta: float) -> void:
	elapsed += delta
	if elapsed >= 0.35:
		elapsed = 0.0
		build_lods()
