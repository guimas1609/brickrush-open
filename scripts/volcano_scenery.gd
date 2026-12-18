extends RefCounted

const GRID := 256
const STEP := 6.5
const ORIGIN := Vector2(-832.0, -832.0)
const CONFIG := preload("res://scripts/volcano_config.gd")

var noise := FastNoiseLite.new()
var basalt_material: StandardMaterial3D
var height_samples := PackedFloat32Array()
var lava_material: ShaderMaterial

func build(track: RacingTrack, root: Node3D) -> void:
	noise.seed = 69173
	noise.frequency = 0.008
	noise.fractal_octaves = 4
	basalt_material = _derive_basalt_material()
	lava_material = ShaderMaterial.new()
	lava_material.shader = preload("res://assets/shaders/volcano_lava_ground.gdshader")
	height_samples = _make_height_field(track)
	_add_terrain(root, height_samples)
	_add_driveable_rock_strip(track, root)
	_add_volcano_base_rocks(track, root, height_samples)
	_add_ground_cover(root, height_samples)
	_add_volcano_forest_lod(track, root, height_samples)
	_add_truss_supports(track, root, height_samples)

func ground_height(x: float, z: float) -> float:
	return _height_at(height_samples, x, z)

func _process(_delta: float) -> void:
	if lava_material:
		lava_material.set_shader_parameter("animation_time", Time.get_ticks_msec() * 0.001)

func _base_height(x: float, z: float) -> float:
	var broad := noise.get_noise_2d(x, z)
	var fine := noise.get_noise_2d(x * 2.1 + 93, z * 2.1 - 41)
	var radial := Vector2(x, z).length()
	var uplift := 5.0 * smoothstep(260.0, 650.0, radial)
	return 8.0 + broad * 3.2 + fine * 1.4 + uplift

func _derive_basalt_material() -> StandardMaterial3D:
	# low_poly_lava.glb has no rock texture: use its darker red surface as a
	# material source, then mute it to volcanic basalt for the drivable section.
	var asset := (load("res://arquivos para mapa novo/low_poly_lava.glb") as PackedScene).instantiate()
	var darkest: StandardMaterial3D
	var stack: Array[Node] = [asset]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if node is MeshInstance3D and (node as MeshInstance3D).mesh:
			var mesh := (node as MeshInstance3D).mesh
			for surface in range(mesh.get_surface_count()):
				var candidate := mesh.surface_get_material(surface) as StandardMaterial3D
				if candidate and (darkest == null or candidate.albedo_color.get_luminance() < darkest.albedo_color.get_luminance()):
					darkest = candidate
		for child in node.get_children(): stack.append(child)
	var material := (darkest.duplicate() as StandardMaterial3D) if darkest else StandardMaterial3D.new()
	material.albedo_color = Color("545a60")
	material.roughness = 1.0
	material.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	material.metallic = 0.08
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	asset.free()
	return material

func _make_height_field(_track: RacingTrack) -> PackedFloat32Array:
	var heights := PackedFloat32Array()
	heights.resize((GRID + 1) * (GRID + 1))
	for iz in range(GRID + 1):
		for ix in range(GRID + 1):
			var x := ORIGIN.x + float(ix) * STEP
			var z := ORIGIN.y + float(iz) * STEP
			heights[iz * (GRID + 1) + ix] = _base_height(x, z)
	return heights

func _add_terrain(root: Node3D, heights: PackedFloat32Array) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for iz in range(GRID + 1):
		for ix in range(GRID + 1):
			var x := ORIGIN.x + float(ix) * STEP
			var z := ORIGIN.y + float(iz) * STEP
			var index := iz * (GRID + 1) + ix
			var y := heights[index]
			var left := heights[iz * (GRID + 1) + maxi(0, ix - 1)]
			var right := heights[iz * (GRID + 1) + mini(GRID, ix + 1)]
			var back := heights[maxi(0, iz - 1) * (GRID + 1) + ix]
			var front := heights[mini(GRID, iz + 1) * (GRID + 1) + ix]
			tool.set_normal(Vector3(left - right, STEP * 2.0, back - front).normalized())
			tool.add_vertex(Vector3(x, y, z))
	for iz in range(GRID):
		for ix in range(GRID):
			var a := iz * (GRID + 1) + ix
			for vertex in [a, a + 1, a + GRID + 1, a + 1, a + GRID + 2, a + GRID + 1]:
				tool.add_index(vertex)
	var terrain := MeshInstance3D.new()
	terrain.name = "VolcanicAshland"
	terrain.mesh = tool.commit()
	terrain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(terrain)
	terrain.material_override = lava_material

func _add_volcano_base_rocks(track: RacingTrack, root: Node3D, heights: PackedFloat32Array) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 88041
	var rock_mesh := SphereMesh.new()
	rock_mesh.radial_segments = 7
	rock_mesh.rings = 3
	for ordinal in range(32):
		var angle := TAU * float(ordinal) / 32.0
		var radius := CONFIG.VOLCANO_WIDTH * 0.5 + rng.randf_range(-8.0, 22.0)
		var at := Vector3(CONFIG.VOLCANO_CENTER.x + cos(angle) * radius, 0.0, CONFIG.VOLCANO_CENTER.y + sin(angle) * radius)
		var clearance := INF
		for point in track.points:
			clearance = minf(clearance, Vector2(point.x - at.x, point.z - at.z).length())
		if clearance < 28.0: continue
		var mesh := MeshInstance3D.new()
		mesh.mesh = rock_mesh
		mesh.material_override = basalt_material
		mesh.scale = Vector3(rng.randf_range(9.0, 18.0), rng.randf_range(4.0, 8.0), rng.randf_range(7.0, 14.0))
		mesh.position = Vector3(at.x, _height_at(heights, at.x, at.z) + mesh.scale.y * 0.35, at.z)
		mesh.rotation.y = rng.randf_range(0.0, TAU)
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mesh)

func _add_truss_supports(track: RacingTrack, root: Node3D, heights: PackedFloat32Array) -> void:
	var support_positions: Array[Vector3] = []
	var previous_tops: Array[Vector3] = []
	var previous_bases: Array[Vector3] = []
	var truss_spans: Array[Vector2i] = []
	var points: PackedVector3Array = track.points
	var sides: PackedVector3Array = track.get("road_sides")
	var previous_index := -1
	for index in range(0, points.size(), CONFIG.SUPPORT_SPACING):
		var center: Vector3 = points[index]
		var gap_between := false
		if previous_index >= 0:
			for probe in range(previous_index + 1, index + 1):
				if track.call("_is_jump_gap", points[probe]):
					gap_between = true
					break
		if gap_between:
			previous_tops.clear()
			previous_bases.clear()
		if track.call("_is_jump_gap", center):
			previous_index = index
			continue
		var top_left := center - sides[index] * 8.3 - Vector3.UP * 1.45
		var top_right := center + sides[index] * 8.3 - Vector3.UP * 1.45
		var base_left := Vector3(top_left.x, _height_at(heights, top_left.x, top_left.z), top_left.z)
		var base_right := Vector3(top_right.x, _height_at(heights, top_right.x, top_right.z), top_right.z)
		for pair in [[base_left, top_left], [base_right, top_right]]:
			track.beam(root, pair[0], pair[1], 0.95, Color("53616b"))
			var footing := Vector3(pair[0].x, pair[0].y + 0.45, pair[0].z)
			RacingGeometry.box(root, Vector3(3.5, 0.9, 3.5), footing, Color("707a7e"))
			support_positions.append(pair[0])
		track.beam(root, top_left, top_right, 0.62, Color("839097"))
		if not previous_tops.is_empty():
			for side_index in 2:
				track.beam(root, previous_bases[side_index], [top_left, top_right][side_index], 0.34, Color("7d898e"))
				track.beam(root, [base_left, base_right][side_index], previous_tops[side_index], 0.34, Color("7d898e"))
			truss_spans.append(Vector2i(previous_index, index))
		previous_tops = [top_left, top_right]
		previous_bases = [base_left, base_right]
		previous_index = index
	track.set_meta("volcano_support_positions", support_positions)
	track.set_meta("volcano_truss_spans", truss_spans)

func _add_ground_cover(root: Node3D, heights: PackedFloat32Array) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 37421
	var mesh := SphereMesh.new()
	mesh.radial_segments = 6
	mesh.rings = 3
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 1.0
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	multi.mesh = mesh
	var transforms: Array[Transform3D] = []
	var colors: Array[Color] = []
	for _instance in range(11500):
		var x := rng.randf_range(-820.0, 820.0)
		var z := rng.randf_range(-820.0, 820.0)
		if Vector2(x - CONFIG.VOLCANO_CENTER.x, z - CONFIG.VOLCANO_CENTER.y).length() < CONFIG.VOLCANO_WIDTH * 0.5 + 12.0: continue
		var y := _height_at(heights, x, z)
		var scale := Vector3(rng.randf_range(0.45, 1.0), rng.randf_range(0.14, 0.42), rng.randf_range(0.45, 1.0))
		transforms.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled_local(scale), Vector3(x, y + 0.12, z)))
		var tint := rng.randf()
		colors.append(Color(0.58 + tint * 0.28, 0.72 + tint * 0.24, 0.48 + tint * 0.30))
	multi.instance_count = transforms.size()
	for index in transforms.size():
		multi.set_instance_transform(index, transforms[index])
		multi.set_instance_color(index, colors[index])
	var groundcover := MultiMeshInstance3D.new()
	groundcover.name = "VolcanoLowVegetation"
	groundcover.multimesh = multi
	groundcover.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	groundcover.material_override = material
	groundcover.visibility_range_end = 180.0
	groundcover.visibility_range_end_margin = 20.0
	root.add_child(groundcover)

func _add_driveable_rock_strip(track: RacingTrack, root: Node3D) -> void:
	# Appearance only: the Asphalt StaticBody and its asphalt surface resource stay intact.
	var boundaries: Array[int] = track.get("sector_boundaries")
	if boundaries.size() < 5: return
	var begin := int(boundaries[3])
	var finish := int(boundaries[4])
	var distances: PackedFloat32Array = track.get("distances")
	var road_sides: PackedVector3Array = track.get("road_sides")
	var begin_distance: float = distances[begin]
	var finish_distance: float = distances[finish]
	var total := finish_distance - begin_distance
	if total <= 0.0: return
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var basalt := basalt_material.albedo_color
	var asphalt := Color("424249")
	var fade_length := 24.0
	for index in range(begin, finish):
		var next := index + 1
		var a: Vector3 = track.points[index] + Vector3.UP * 0.045
		var b: Vector3 = track.points[next] + Vector3.UP * 0.045
		var side_a: Vector3 = road_sides[index]
		var side_b: Vector3 = road_sides[next]
		var traveled := distances[index] - begin_distance
		var blend_a := smoothstep(0.0, fade_length, traveled) * (1.0 - smoothstep(total - fade_length, total, traveled))
		var blend_b := smoothstep(0.0, fade_length, traveled + a.distance_to(b)) * (1.0 - smoothstep(total - fade_length, total, traveled + a.distance_to(b)))
		var color_a := asphalt.lerp(Color("aaa49b"), blend_a)
		var color_b := asphalt.lerp(Color("aaa49b"), blend_b)
		var left_a: Vector3 = a - side_a * 8.0
		var right_a: Vector3 = a + side_a * 8.0
		var right_b: Vector3 = b + side_b * 8.0
		var left_b: Vector3 = b - side_b * 8.0
		var vertices := [left_a, right_b, right_a, left_a, left_b, right_b]
		var colors := [color_a, color_b, color_a, color_a, color_b, color_b]
		for vertex_index in vertices.size():
			tool.set_normal(Vector3.UP)
			tool.set_color(colors[vertex_index])
			tool.add_vertex(vertices[vertex_index])
	var strip := MeshInstance3D.new()
	strip.name = "SecondSCurveBasaltSurface"
	strip.mesh = tool.commit()
	var material := ShaderMaterial.new()
	material.shader = preload("res://assets/shaders/volcano_rock_road.gdshader")
	material.set_shader_parameter("rock_albedo", preload("res://assets/textures/rock/rock_01_diff_1k.jpg"))
	material.set_shader_parameter("rock_normal", preload("res://assets/textures/rock/rock_01_nor_gl_1k.jpg"))
	material.set_shader_parameter("rock_roughness", preload("res://assets/textures/rock/rock_01_rough_1k.jpg"))
	strip.material_override = material
	strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(strip)

func _height_at(heights: PackedFloat32Array, x: float, z: float) -> float:
	var ix := clampi(roundi((x - ORIGIN.x) / STEP), 0, GRID)
	var iz := clampi(roundi((z - ORIGIN.y) / STEP), 0, GRID)
	return heights[iz * (GRID + 1) + ix]

func _add_volcano_forest_lod(track: RacingTrack, root: Node3D, heights: PackedFloat32Array) -> void:
	# Reuse Rio tree meshes, batching and LOD. Here the road is raised above the canopy,
	# so trees can safely grow below the deck after checking vertical clearance.
	var rio := preload("res://scripts/cristo_scenery.gd").new()
	var rio_heights := PackedFloat32Array()
	rio_heights.resize((GRID + 1) * (GRID + 1))
	for iz in range(GRID + 1):
		var z := -650.0 + float(iz) * STEP
		for ix in range(GRID + 1):
			var x := ORIGIN.x + float(ix) * STEP
			rio_heights[iz * (GRID + 1) + ix] = _height_at(heights, x, z)
	rio.height_samples = rio_heights
	rio._setup()
	rio.foliage_material = ShaderMaterial.new()
	rio.foliage_material.shader = preload("res://assets/shaders/rio_foliage.gdshader")
	rio.foliage_material.set_shader_parameter("foliage", preload("res://assets/textures/rio/atlantic_tree.png"))
	var branches := rio._colored_tree(preload("res://assets/models/tree_low.res"))
	var canopy := rio._colored_tree(preload("res://assets/models/tree_canopy_lod.res"))
	var billboard := QuadMesh.new()
	billboard.size = Vector2(4.7, 4.7)
	var rng := RandomNumberGenerator.new()
	rng.seed = 54163
	var chunks: Dictionary = {}
	var points: PackedVector3Array = track.points
	var road_columns: Dictionary = {}
	for point: Vector3 in points:
		var cell := Vector2i(floori(point.x / 32.0), floori(point.z / 32.0))
		if not road_columns.has(cell): road_columns[cell] = []
		road_columns[cell].append(point)
	for _candidate in range(24000):
		var x := rng.randf_range(-800.0, 800.0)
		var z := rng.randf_range(-800.0, 800.0)
		if Vector2(x - CONFIG.VOLCANO_CENTER.x, z - CONFIG.VOLCANO_CENTER.y).length() < CONFIG.VOLCANO_WIDTH * 0.5 + 12.0: continue
		var y := _height_at(heights, x, z)
		if rng.randf() > 0.60: continue
		var slope := Vector2(_height_at(heights, x + 3.0, z) - _height_at(heights, x - 3.0, z), _height_at(heights, x, z + 3.0) - _height_at(heights, x, z - 3.0)).length() / 6.0
		if slope > 1.2: continue
		var size := rng.randf_range(1.0, 2.1)
		var tree_height_scale := size * rng.randf_range(0.9, 1.15)
		var safe := true
		var cell := Vector2i(floori(x / 32.0), floori(z / 32.0))
		for dx in range(-1, 2):
			for dz in range(-1, 2):
				for point: Vector3 in road_columns.get(cell + Vector2i(dx, dz), []):
					var horizontal := Vector2(point.x - x, point.z - z).length()
					if horizontal < 4.0 or (horizontal < 18.0 and point.y - (y + tree_height_scale * 10.0) < 3.0):
						safe = false
						break
				if not safe: break
			if not safe: break
		if not safe: continue
		var key := Vector2i(floori(x / 55.0), floori(z / 55.0))
		if not chunks.has(key): chunks[key] = {"poses": [], "colors": []}
		var proportions := Vector3(rng.randf_range(0.85, 1.2), rng.randf_range(0.9, 1.15), rng.randf_range(0.85, 1.2))
		chunks[key].poses.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled_local(proportions * size), Vector3(x, y - 0.12, z)))
		var tint := rng.randf()
		chunks[key].colors.append(Color(0.72 + tint * 0.22, 0.84 + tint * 0.14, 0.69 + tint * 0.2))
	for key: Vector2i in chunks:
		var positions: Array = chunks[key].poses
		var colors: Array = chunks[key].colors
		var center := Vector3(key.x * 55 + 27.5, 35, key.y * 55 + 27.5)
		rio._tree_batch(root, positions, colors, center, branches, "NaturalTreeBranches", 0, 125, true)
		rio._tree_batch(root, positions, colors, center, canopy, "AtlanticNearLeaves", 0, 65, true)
		var far := rio._tree_batch(root, positions, colors, center, billboard, "AtlanticCanopy", 45, 1500, false, true)
		far.material_override = rio.foliage_material
