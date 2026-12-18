extends "res://scripts/track.gd"

func _init() -> void:
	include_default_landmarks = false
	safe_tree_clearance = true

const TARGET_LENGTH_M := 4309.0
const TARGET_RELIEF_M := 56.0
const TRACK_SAMPLE_SPACING_M := 8.0
const GEOJSON_PATH := "res://assets/track_data/interlagos_gp.geojson"
const METERS_PER_DEGREE := 111320.0
var terrain_noise := FastNoiseLite.new()
var distances := PackedFloat32Array()
var checkpoint_anchors := PackedVector3Array()
var terrain_area := Rect2()
var terrain_nx := 0
var terrain_nz := 0
var terrain_heights := PackedFloat32Array()
var terrain_road_distances := PackedFloat32Array()
var safe_join_extents := PackedFloat32Array()
var interlagos_stand_footprints: Array[Dictionary] = []

func _build_points() -> void:
	points.clear()
	length_m = 0.0
	# The x/z centerline is projected from the current 4.309 km GP GeoJSON trace.
	# Source and MIT attribution are retained beside the data under assets/track_data.
	var file := FileAccess.open(GEOJSON_PATH, FileAccess.READ)
	if file == null:
		push_error("Interlagos centerline data is missing: %s" % GEOJSON_PATH)
		return
	var document: Variant = JSON.parse_string(file.get_as_text())
	if not document is Dictionary or not document.get("features", []) is Array or document.features.is_empty():
		push_error("Interlagos GeoJSON is invalid")
		return
	var coordinates: Variant = document.features[0].get("geometry", {}).get("coordinates", [])
	if not coordinates is Array or coordinates.size() < 3:
		push_error("Interlagos GeoJSON has no centerline")
		return
	var origin_lon := float(coordinates[0][0])
	var origin_lat := float(coordinates[0][1])
	var latitude_scale := cos(deg_to_rad(origin_lat))
	var centerline := PackedVector2Array()
	for coordinate in coordinates:
		var x := (float(coordinate[0]) - origin_lon) * METERS_PER_DEGREE * latitude_scale
		var z := -(float(coordinate[1]) - origin_lat) * METERS_PER_DEGREE
		centerline.append(Vector2(x, z))
	if centerline[0].distance_to(centerline[-1]) < 0.1: centerline.resize(centerline.size() - 1)
	var raw_length := 0.0
	for i in centerline.size(): raw_length += centerline[i].distance_to(centerline[(i + 1) % centerline.size()])
	var horizontal_scale := TARGET_LENGTH_M / raw_length
	var traveled := 0.0
	for i in centerline.size():
		var p := centerline[i] * horizontal_scale
		var progress := traveled / raw_length
		points.append(Vector3(p.x, _elevation(progress), p.y))
		traveled += centerline[i].distance_to(centerline[(i + 1) % centerline.size()])
	# Fit the projected horizontal trace and the elevation profile to the official
	# 4.309 km centerline length together.
	for _iteration in 4:
		length_m = 0.0
		for i in points.size(): length_m += points[i].distance_to(points[(i + 1) % points.size()])
		var correction := TARGET_LENGTH_M / length_m
		for i in points.size(): points[i] = Vector3(points[i].x * correction, points[i].y, points[i].z * correction)
	checkpoint_anchors.resize(4)
	for checkpoint in range(1, 5):
		checkpoint_anchors[checkpoint - 1] = points[int(round(float(points.size()) * float(checkpoint) / 5.0)) % points.size()]
	# Keep road, collision, checkpoints, AI and lap-distance lookups on the same
	# evenly spaced centerline. The first geographic point remains the start anchor.
	_resample_centerline()
	length_m = 0.0
	distances.resize(points.size())
	var distance_along := 0.0
	for i in points.size():
		distances[i] = distance_along
		distance_along += points[i].distance_to(points[(i + 1) % points.size()])
	length_m = distance_along

func _elevation(progress: float) -> float:
	# Smoothed grade follows the official profile: the Senna S is the summit,
	# Curva do Lago is the low point, then the final sector climbs to the pits.
	var knots: Array[Vector2] = [
		Vector2(0.0, 48.0), Vector2(0.035, TARGET_RELIEF_M), Vector2(0.10, 47.0),
		Vector2(0.13, 45.42), Vector2(0.27, 0.0),
		Vector2(0.34, 5.0), Vector2(0.49, 11.0), Vector2(0.64, 17.0),
		Vector2(0.71, 22.0), Vector2(0.85, 38.0), Vector2(0.96, 47.0), Vector2(1.0, 48.0)
	]
	for i in range(knots.size() - 1):
		if progress <= knots[i + 1].x:
			var t := inverse_lerp(knots[i].x, knots[i + 1].x, progress)
			return lerpf(knots[i].y, knots[i + 1].y, smoothstep(0.0, 1.0, t))
	return knots.back().y

func _resample_centerline() -> void:
	if points.size() < 3: return
	var source := points.duplicate()
	var cumulative := PackedFloat32Array()
	cumulative.resize(source.size() + 1)
	for i in source.size():
		cumulative[i + 1] = cumulative[i] + Vector2(source[i].x, source[i].z).distance_to(Vector2(source[(i + 1) % source.size()].x, source[(i + 1) % source.size()].z))
	var total := cumulative[-1]
	var sample_count := maxi(3, roundi(total / TRACK_SAMPLE_SPACING_M))
	var spacing := total / float(sample_count)
	points.resize(sample_count)
	var segment := 0
	for i in sample_count:
		var target_distance := float(i) * spacing
		while segment < source.size() - 1 and cumulative[segment + 1] < target_distance:
			segment += 1
		var segment_length := cumulative[segment + 1] - cumulative[segment]
		var fraction := (target_distance - cumulative[segment]) / maxf(segment_length, 0.001)
		var horizontal_point := Vector2(source[segment].x, source[segment].z).lerp(Vector2(source[(segment + 1) % source.size()].x, source[(segment + 1) % source.size()].z), fraction)
		points[i] = Vector3(horizontal_point.x, _elevation(target_distance / total), horizontal_point.y)
	# Re-space on the final 3D arc length while re-evaluating elevation from the
	# corresponding horizontal progress, so sampled points do not linearize the grade.
	var arc_source := points.duplicate()
	var arc_cumulative := PackedFloat32Array()
	var horizontal_cumulative := PackedFloat32Array()
	arc_cumulative.resize(arc_source.size() + 1)
	horizontal_cumulative.resize(arc_source.size() + 1)
	for i in arc_source.size():
		var next_point := arc_source[(i + 1) % arc_source.size()]
		arc_cumulative[i + 1] = arc_cumulative[i] + arc_source[i].distance_to(next_point)
		horizontal_cumulative[i + 1] = horizontal_cumulative[i] + Vector2(arc_source[i].x, arc_source[i].z).distance_to(Vector2(next_point.x, next_point.z))
	var arc_total := arc_cumulative[-1]
	var arc_samples := maxi(3, roundi(arc_total / TRACK_SAMPLE_SPACING_M))
	var arc_spacing := arc_total / float(arc_samples)
	var evenly_spaced := PackedVector3Array()
	evenly_spaced.resize(arc_samples)
	segment = 0
	for i in arc_samples:
		var target_distance := float(i) * arc_spacing
		while segment < arc_source.size() - 1 and arc_cumulative[segment + 1] < target_distance:
			segment += 1
		var segment_length := arc_cumulative[segment + 1] - arc_cumulative[segment]
		var fraction := (target_distance - arc_cumulative[segment]) / maxf(segment_length, 0.001)
		var a := arc_source[segment]
		var b := arc_source[(segment + 1) % arc_source.size()]
		var horizontal_progress := lerpf(horizontal_cumulative[segment], horizontal_cumulative[segment + 1], fraction) / maxf(horizontal_cumulative[-1], 0.001)
		var xz := Vector2(a.x, a.z).lerp(Vector2(b.x, b.z), fraction)
		evenly_spaced[i] = Vector3(xz.x, _elevation(horizontal_progress), xz.y)
	points = evenly_spaced

func spawn_transform() -> Transform3D:
	return road_transform(0)

func road_transform(index: int) -> Transform3D:
	index = posmod(index, points.size())
	var tangent := (points[(index + 1) % points.size()] - points[index]).normalized()
	return Transform3D(Basis.looking_at(tangent, Vector3.UP), points[index] + Vector3.UP * 0.9)

func generate() -> void:
	super.generate()
	var root := get_node("Generated")
	_remove_prototype_barriers(root)
	var bounds := Rect2(Vector2(points[0].x, points[0].z), Vector2.ZERO)
	for point in points: bounds = bounds.expand(Vector2(point.x, point.z))
	var ground := get_node_or_null("Generated/StaticBody3D") as StaticBody3D
	if ground and ground.get_child_count() > 1 and ground.get_child(1) is CollisionShape3D:
		var collision := ground.get_child(1) as CollisionShape3D
		var shape := collision.shape as BoxShape3D
		if shape:
			shape.size = Vector3(bounds.size.x + 500.0, 0.5, bounds.size.y + 500.0)
			var visual := ground.get_child(0) as MeshInstance3D
			if visual: visual.visible = false
		ground.position = Vector3(bounds.get_center().x, -25.0, bounds.get_center().y)
	_build_graded_terrain(bounds)
	_apply_interlagos_runoff_material(root)
	_build_interlagos_curbs(root)
	_build_interlagos_muretas()
	_add_interlagos_crowds(root)
	_build_interlagos_woods(root)
	_build_interlagos_trackside_rhythm(root)
	var tangent := (points[1] - points[0]).normalized()
	var side := tangent.cross(Vector3.UP).normalized()
	var gate0 := root.get_node_or_null("Checkpoint0") as Area3D
	if gate0:
		gate0.position = points[0] + Vector3.UP * 2.0
		gate0.rotation.y = atan2(-tangent.x, -tangent.z)
		gate0.set_meta("direction", tangent)
	for checkpoint in range(1, 5):
		var index := _nearest_centerline_index(checkpoint_anchors[checkpoint - 1])
		var gate := root.get_node_or_null("Checkpoint%d" % checkpoint) as Area3D
		if gate:
			var direction := (points[(index + 1) % points.size()] - points[index]).normalized()
			gate.position = points[index] + Vector3.UP * 2.0
			gate.rotation.y = atan2(-direction.x, -direction.z)
			gate.set_meta("direction", direction)
	# Replace the prototype track's fixed-location start tiles with a start line on
	# this same surveyed centerline used by the road, grid, checkpoints and minimap.
	for child in root.get_children():
		if child is MeshInstance3D and child.mesh is BoxMesh:
			var box := child.mesh as BoxMesh
			if is_equal_approx(box.size.x, 1.0) and is_equal_approx(box.size.y, 0.015) and is_equal_approx(box.size.z, 0.65): child.queue_free()
	for column in 12:
		for row in 2:
			var tile := RacingGeometry.box(root, Vector3(1.0, 0.015, 0.65), points[0] + side * (float(column) - 5.5) + tangent * (float(row) - 0.5) * 0.65 + Vector3.UP * 0.03, Color.WHITE if (column + row) % 2 == 0 else Color("17222d"))
			tile.look_at(tile.global_position - tangent, Vector3.UP)

func _remove_prototype_barriers(root: Node3D) -> void:
	for child in root.get_children():
		if child is StaticBody3D and child.has_meta("prototype_track_barrier"):
			root.remove_child(child)
			child.free()

func _apply_interlagos_runoff_material(root: Node3D) -> void:
	var runoff := root.get_node_or_null("Runoff") as StaticBody3D
	if not runoff or runoff.get_child_count() == 0: return
	var visual := runoff.get_child(0) as MeshInstance3D
	if not visual: return
	var material := ShaderMaterial.new()
	material.shader = preload("res://assets/shaders/interlagos_runoff.gdshader")
	material.set_shader_parameter("sand_texture", preload("res://assets/textures/egypt/sand_ripples_generated_v1.png"))
	material.set_shader_parameter("rock_texture", preload("res://assets/textures/rock/rock_01_diff_1k.jpg"))
	visual.material_override = material

func _build_interlagos_curbs(root: Node3D) -> void:
	var original := root.get_node_or_null("Curbs")
	if original:
		root.remove_child(original)
		original.free()
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side_sign: float in [-1.0, 1.0]:
		var stripe_index := 0
		for segment in points.size():
			var next := (segment + 1) % points.size()
			var start_edge := _curb_cross_section(segment, side_sign)
			var end_edge := _curb_cross_section(next, side_sign)
			var stripe_count := maxi(1, roundi(points[segment].distance_to(points[next])))
			if next == 0 and (stripe_index + stripe_count) % 2 != 0:
				stripe_count += 1
			for stripe in stripe_count:
				var start := float(stripe) / stripe_count
				var finish := float(stripe + 1) / stripe_count
				var a := start_edge[0].lerp(end_edge[0], start)
				var b := start_edge[1].lerp(end_edge[1], start)
				var c := start_edge[1].lerp(end_edge[1], finish)
				var d := start_edge[0].lerp(end_edge[0], finish)
				var color := Color("f12632") if stripe_index % 2 == 0 else Color("fff8eb")
				for vertex: Vector3 in [a, c, b, a, d, c]:
					tool.set_color(color)
					tool.set_normal(Vector3.UP)
					tool.add_vertex(vertex)
				stripe_index += 1
	var mesh := tool.commit()
	var body := StaticBody3D.new()
	body.name = "InterlagosCurbs"
	body.collision_layer = 1
	body.collision_mask = 6
	body.set_meta("surface", preload("res://resources/curb.tres"))
	root.add_child(body)
	var visual := MeshInstance3D.new()
	visual.name = "LowMeasuredZebras"
	visual.mesh = mesh
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 0.86
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	visual.material_override = material
	visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(visual)
	var collider := CollisionShape3D.new()
	var shape := mesh.create_trimesh_shape()
	shape.backface_collision = true
	collider.shape = shape
	body.add_child(collider)

func _centerline_segment_at_distance(at_distance: float) -> int:
	var wrapped := fposmod(at_distance, length_m)
	var low := 0
	var high := distances.size() - 1
	while low < high:
		var middle: int = floori(float(low + high + 1) * 0.5)
		if distances[middle] <= wrapped: low = middle
		else: high = middle - 1
	return low

func index_at_distance(at_distance: float) -> int:
	return _centerline_segment_at_distance(at_distance)

func _curb_cross_section(index: int, side_sign: float) -> PackedVector3Array:
	var point := points[index]
	var tangent := (points[(index + 1) % points.size()] - points[posmod(index - 1, points.size())]).normalized()
	var side := tangent.cross(Vector3.UP) * side_sign
	var inner := point + side * road_width * 0.5 + Vector3.UP * 0.08
	return PackedVector3Array([inner, inner + side.normalized() * 0.85])

func _build_interlagos_muretas() -> void:
	var old := get_node_or_null("InterlagosContinuousMuretas")
	if old:
		remove_child(old)
		old.free()
	var body := StaticBody3D.new()
	body.name = "InterlagosContinuousMuretas"
	body.collision_layer = 1
	body.collision_mask = 6
	add_child(body)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	if safe_join_extents.size() != points.size():
		safe_join_extents.resize(points.size())
		for i in points.size(): safe_join_extents[i] = _safe_join_extent(i)
	for side_sign: float in [-1.0, 1.0]:
		var inner_bottom := PackedVector3Array()
		var outer_bottom := PackedVector3Array()
		var inner_top := PackedVector3Array()
		var outer_top := PackedVector3Array()
		for i in points.size():
			var point := points[i]
			var tangent := (points[(i + 1) % points.size()] - points[posmod(i - 1, points.size())]).normalized()
			var side := tangent.cross(Vector3.UP)
			var road_edge := point + side * road_width * 0.5 * side_sign
			var outward := (road_edge - point).normalized()
			var runoff_edge := road_edge + outward * 5.8
			var centerline_offset := Vector2(runoff_edge.x - point.x, runoff_edge.z - point.z).length()
			var far_edge := runoff_edge + outward * maxf(0.1, safe_join_extents[i] - centerline_offset)
			var destination_height := _terrain_mesh_height(far_edge.x, far_edge.z)
			var wall_center := runoff_edge + outward * 0.36
			var wall_inner := wall_center - outward * 0.12
			var wall_outer := wall_center + outward * 0.12
			var t := clampf(0.36 / maxf(0.1, safe_join_extents[i] - centerline_offset), 0.0, 1.0)
			var base_height := lerpf(point.y, destination_height, smoothstep(0.0, 1.0, t))
			base_height = maxf(base_height, _terrain_mesh_height(wall_center.x, wall_center.z)) + 0.04
			wall_inner.y = base_height
			wall_outer.y = base_height
			inner_bottom.append(wall_inner)
			outer_bottom.append(wall_outer)
			inner_top.append(wall_inner + Vector3.UP * 0.55)
			outer_top.append(wall_outer + Vector3.UP * 0.55)
		for i in points.size():
			var next := (i + 1) % points.size()
			_add_wall_quad(tool, inner_bottom[i], inner_top[i], inner_top[next], inner_bottom[next])
			_add_wall_quad(tool, outer_bottom[i], outer_bottom[next], outer_top[next], outer_top[i])
			_add_wall_quad(tool, inner_top[i], outer_top[i], outer_top[next], inner_top[next])
			_add_wall_quad(tool, inner_bottom[i], inner_bottom[next], outer_bottom[next], outer_bottom[i])
	tool.generate_normals()
	var mesh := tool.commit()
	var visual := MeshInstance3D.new()
	visual.name = "GradeFollowingMuretas"
	visual.mesh = mesh
	var material := RacingGeometry.material(Color("b9b8a9"))
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	visual.material_override = material
	visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(visual)
	var collider := CollisionShape3D.new()
	var shape := mesh.create_trimesh_shape()
	shape.backface_collision = true
	collider.shape = shape
	body.add_child(collider)

func _add_wall_quad(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	for vertex: Vector3 in [a, c, b, a, d, c]: tool.add_vertex(vertex)

func _add_interlagos_crowds(root: Node3D) -> void:
	interlagos_stand_footprints.clear()
	var placements: Array[Vector2] = [
		Vector2(0.93, 88.0), Vector2(0.055, 82.0), Vector2(0.17, 86.0),
		Vector2(0.29, 76.0), Vector2(0.40, 72.0), Vector2(0.53, 76.0),
		Vector2(0.67, 78.0), Vector2(0.78, 82.0)
	]
	for stand_index in placements.size():
		var width := placements[stand_index].y
		var preferred_distance := placements[stand_index].x * length_m
		for offset: float in [0.0, -70.0, 70.0, -130.0, 130.0, -230.0, 230.0]:
			var station_distance := fposmod(preferred_distance + offset, length_m)
			var segment := _centerline_segment_at_distance(station_distance)
			var next := (segment + 1) % points.size()
			var segment_end := distances[next] if next > segment else length_m
			var fraction := (station_distance - distances[segment]) / maxf(0.001, segment_end - distances[segment])
			var road_point := points[segment].lerp(points[next], fraction)
			var tangent0 := (points[(segment + 1) % points.size()] - points[posmod(segment - 1, points.size())]).normalized()
			var tangent1 := (points[(next + 1) % points.size()] - points[posmod(next - 1, points.size())]).normalized()
			var tangent := tangent0.lerp(tangent1, fraction).normalized()
			var side := tangent.cross(Vector3.UP).normalized()
			for side_sign: float in [-1.0, 1.0]:
				var outward := side * side_sign
				# Place the front apron about 6m behind the mureta and outside the run-off.
				var center := road_point + outward * (road_width * 0.5 + 14.0)
				var basis := Basis.looking_at(-outward, Vector3.UP)
				if not _crowd_footprint_is_clear(basis, center, width): continue
				var too_close := false
				for other: Dictionary in interlagos_stand_footprints:
					var other_center: Vector3 = other.center
					var required_gap := maxf(115.0, (width + float(other.width)) * 0.5 + 30.0)
					if Vector2(center.x - other_center.x, center.z - other_center.z).length() < required_gap:
						too_close = true
						break
				if too_close: continue
				var support_samples: Array[Vector3] = []
				var support_columns := maxi(4, ceili(width / 12.0))
				for column in range(support_columns + 1):
					var x := lerpf(-width * 0.44, width * 0.44, float(column) / float(support_columns))
					for z: float in [-0.5, 8.6]:
						var foot := center + basis * Vector3(x, 0.0, z)
						support_samples.append(Vector3(x, _visible_ground_height(foot.x, foot.z), z))
				var base_y := -INF
				for sample: Vector3 in support_samples: base_y = maxf(base_y, sample.y)
				base_y += 0.12
				var stand := preload("res://scenes/crowd_grandstand.tscn").instantiate() as Node3D
				stand.name = "InterlagosBrazilStand_%02d" % stand_index
				stand.size_preset = "L"
				stand.width_override = width
				stand.occupancy = 0.96
				stand.primary_color = Color("18713f")
				stand.secondary_color = Color("f0c719")
				stand.uniform_shirts = true
				stand.banner_text = "TORCIDA BRASILEIRA"
				stand.roof_enabled = false
				stand.collision_enabled = false
				stand.animate_crowd = GameSelection.graphics_quality > 0
				stand.crowd_seed = 91031 + stand_index * 409
				root.add_child(stand)
				stand.transform = Transform3D(basis, Vector3(center.x, base_y, center.z))
				for sample: Vector3 in support_samples:
					var support_bottom := sample.y - base_y
					var support_top := -0.10
					var support_height := support_top - support_bottom
					if support_height < 0.12 or support_height > 65.0: continue
					var post := RacingGeometry.box(stand, Vector3(0.55, support_height, 0.55), Vector3(sample.x, support_bottom + support_height * 0.5, sample.z), Color("65695f"))
					post.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				interlagos_stand_footprints.append({"center": center, "basis": basis, "width": width})
				break

func _build_interlagos_woods(root: Node3D) -> void:
	var old_canopies := root.get_node_or_null("TreeCanopies")
	if old_canopies:
		root.remove_child(old_canopies)
		old_canopies.free()
	var rng := RandomNumberGenerator.new()
	rng.seed = 28417
	# Plant a complete lap in short clusters. A deterministic random side pattern
	# keeps the forest continuous without forming uniform rows or crowding both verges.
	var cells: Dictionary = {}
	var station := 0.0
	while station < length_m:
		var index := _centerline_segment_at_distance(station)
		var next_index := (index + 1) % points.size()
		var span_end := distances[next_index] if next_index > index else length_m
		var fraction := clampf((station - distances[index]) / maxf(0.001, span_end - distances[index]), 0.0, 1.0)
		var point := points[index].lerp(points[next_index], fraction)
		var tangent := (points[next_index] - points[posmod(index - 1, points.size())]).normalized()
		var side := tangent.cross(Vector3.UP).normalized()
		var group_size := rng.randi_range(3, 7)
		var primary_side := -1.0 if rng.randf() < 0.5 else 1.0
		var group_count := 2
		for side_group in group_count:
			var side_sign := primary_side if side_group == 0 else -primary_side
			for tree_index in group_size:
				var outward := side * side_sign
				var tree_spacing := rng.randf_range(4.5, 8.0)
				var offset := rng.randf_range(24.0, 42.0)
				var at := point + tangent * (float(tree_index) - float(group_size - 1) * 0.5) * tree_spacing + outward * offset
				# Protect road, shoulders, signs and stands using crown radius as well as trunk distance.
				if _road_distance_xz(at) < 22.0 or _inside_stand_buffer(at): continue
				var height := rng.randf_range(8.0, 14.0) if rng.randf() < 0.68 else rng.randf_range(12.0, 18.0)
				var base := _visible_ground_height(at.x, at.z)
				var lean := rng.randf_range(-0.09, 0.09)
				var width := height * rng.randf_range(0.66, 0.82)
				var basis := Basis(Vector3.FORWARD, lean).scaled(Vector3(width, height, 1.0))
				var pose := Transform3D(basis, Vector3(at.x, base + height * 0.5, at.z))
				var key := Vector2i(floori(at.x / 80.0), floori(at.z / 80.0))
				if not cells.has(key): cells[key] = []
				cells[key].append(pose)
		# A more distant tree belt gives the track a green horizon, but stays behind
		# the near layer and outside the racing corridor and spectator footprints.
		if rng.randf() < 0.62:
			var far_side := -primary_side
			var far_count := rng.randi_range(3, 6)
			for far_index in far_count:
				var far_at := point + tangent * (float(far_index) - float(far_count - 1) * 0.5) * rng.randf_range(6.0, 10.0) + side * far_side * rng.randf_range(58.0, 92.0)
				if _road_distance_xz(far_at) < 48.0 or _inside_stand_buffer(far_at): continue
				var far_height := rng.randf_range(12.0, 18.0)
				var far_base := _visible_ground_height(far_at.x, far_at.z)
				var far_width := far_height * rng.randf_range(0.68, 0.86)
				var far_basis := Basis(Vector3.FORWARD, rng.randf_range(-0.08, 0.08)).scaled(Vector3(far_width, far_height, 1.0))
				var far_pose := Transform3D(far_basis, Vector3(far_at.x, far_base + far_height * 0.5, far_at.z))
				var far_key := Vector2i(floori(far_at.x / 80.0), floori(far_at.z / 80.0))
				if not cells.has(far_key): cells[far_key] = []
				cells[far_key].append(far_pose)
		station += rng.randf_range(32.0, 48.0)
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
	var total_trees := 0
	for cell_key: Vector2i in cells:
		var transforms: Array = cells[cell_key]
		total_trees += transforms.size()
		var woods := Node3D.new()
		woods.name = "InterlagosForestCell_%d_%d" % [cell_key.x, cell_key.y]
		root.add_child(woods)
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = leaf_mesh
		multi.instance_count = transforms.size()
		var min_bound := Vector3(INF, INF, INF)
		var max_bound := Vector3(-INF, -INF, -INF)
		for tree_index in multi.instance_count:
			var pose: Transform3D = transforms[tree_index]
			multi.set_instance_transform(tree_index, pose)
			var half_width := pose.basis.x.length() * 0.5
			var half_height := pose.basis.y.length() * 0.5
			min_bound = min_bound.min(pose.origin - Vector3(half_width, half_height, half_width))
			max_bound = max_bound.max(pose.origin + Vector3(half_width, half_height, half_width))
		var batch := MultiMeshInstance3D.new()
		batch.name = "TestTrackTexturedTrees"
		batch.multimesh = multi
		batch.custom_aabb = AABB(min_bound - Vector3(2.0, 2.0, 2.0), max_bound - min_bound + Vector3(4.0, 4.0, 4.0))
		batch.material_override = leaf_material
		batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		woods.add_child(batch)
	print("INTERLAGOS_FOREST_READY trees=%d cells=%d" % [total_trees, cells.size()])
func _build_interlagos_trackside_rhythm(root: Node3D) -> void:
	var dressing:=Node3D.new()
	dressing.name="InterlagosLandmarkDressing"
	root.add_child(dressing)
	var cues: Array[Dictionary]=[
		{"progress":.012,"name":"LARGADA · BOXES","color":Color("39bfe0")},
		{"progress":.075,"name":"S DO SENNA","color":Color("ffcc24")},
		{"progress":.305,"name":"MIOLO","color":Color("45e875")},
		{"progress":.715,"name":"SUBIDA DOS BOXES","color":Color("ff483b")}
	]
	for cue_index in cues.size():
		var cue: Dictionary=cues[cue_index]
		var station:=float(cue.progress)*length_m
		var segment:=_centerline_segment_at_distance(station)
		var point:=points[segment]
		var tangent: Vector3=(points[(segment+1)%points.size()]-points[posmod(segment-1,points.size())]).normalized()
		var side:=tangent.cross(Vector3.UP).normalized()
		var sign_value:=1.0 if cue_index%2==0 else -1.0
		var at:=point+side*sign_value*16.8
		if _road_distance_xz(at)<14.0 or _inside_stand_buffer(at):
			sign_value*=-1.0
			at=point+side*sign_value*16.8
		if _road_distance_xz(at)<14.0 or _inside_stand_buffer(at): continue
		var cue_root:=Node3D.new()
		cue_root.name="Landmark_%s" % str(cue.name).replace(" ","")
		cue_root.transform=Transform3D(Basis.looking_at(-side*sign_value,Vector3.UP,true),Vector3(at.x,_visible_ground_height(at.x,at.z),at.z))
		dressing.add_child(cue_root)
		var navy:=Color("153b55")
		for x: float in [-2.25,2.25]:
			var post:=RacingGeometry.box(cue_root,Vector3(.12,2.85,.12),Vector3(x,1.42,0),Color("d4d8d3"))
			post.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var panel:=RacingGeometry.box(cue_root,Vector3(4.8,.86,.16),Vector3(0,2.25,0),navy)
		panel.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var stripe:=RacingGeometry.box(cue_root,Vector3(4.8,.12,.18),Vector3(0,2.73,-.005),cue.color)
		stripe.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var title:=Label3D.new()
		title.text=cue.name
		title.font_size=40
		title.pixel_size=.006
		title.position=Vector3(0,2.2,.095)
		title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		title.modulate=Color("f1f4e8")
		cue_root.add_child(title)
	# Three compact braking boards before the Senna S echo the real 150/100/50 m markers.
	for board_index in range(3):
		var station:=fposmod(.075*length_m-150.0+float(board_index)*50.0,length_m)
		var segment:=_centerline_segment_at_distance(station)
		var point:=points[segment]
		var tangent: Vector3=(points[(segment+1)%points.size()]-points[posmod(segment-1,points.size())]).normalized()
		var side:=tangent.cross(Vector3.UP).normalized()
		var at:=point+side*17.0
		if _road_distance_xz(at)<14.0 or _inside_stand_buffer(at): at=point-side*17.0
		if _road_distance_xz(at)<14.0 or _inside_stand_buffer(at): continue
		var marker:=Node3D.new()
		marker.name="SennaBrake%d" % [150-board_index*50]
		var outward:=side if at.distance_to(point+side*17.0)<1.0 else -side
		var facing:=(-tangent-outward*.25).normalized()
		marker.transform=Transform3D(Basis.looking_at(facing,Vector3.UP,true),Vector3(at.x,_visible_ground_height(at.x,at.z),at.z))
		dressing.add_child(marker)
		for post_x: float in [-.50,.50]:
			var post:=RacingGeometry.box(marker,Vector3(.09,.95,.09),Vector3(post_x,.47,0),Color("757d78"))
			post.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var board:=RacingGeometry.box(marker,Vector3(1.25,1.05,.12),Vector3(0,1.45,0),Color("f4f1e7"))
		board.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var label:=Label3D.new()
		label.text=str(150-board_index*50)
		label.font_size=54
		label.pixel_size=.01
		label.position=Vector3(0,1.25,.075)
		label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		label.modulate=Color("172d3d")
		marker.add_child(label)
	_add_near_track_planting(dressing)

func _add_near_track_planting(parent: Node3D) -> void:
	var poses: Array[Transform3D]=[]
	var colors: Array[Color]=[]
	var rng:=RandomNumberGenerator.new()
	rng.seed=9202517
	# Short planted pockets at the Senna S, Miolo and climbing final sector.
	for interval: Vector2 in [Vector2(.07,.13),Vector2(.28,.35),Vector2(.68,.76),Vector2(.88,.92)]:
		var first:=int(interval.x*float(points.size()))
		var last:=int(interval.y*float(points.size()))
		for index in range(first,last,8):
			var point:=points[index%points.size()]
			var tangent: Vector3=(points[(index+1)%points.size()]-points[posmod(index-1,points.size())]).normalized()
			var side:=tangent.cross(Vector3.UP).normalized()
			var sign_value:=1.0 if floori(float(index)/8.0)%2==0 else -1.0
			for plant_index in range(4):
				var along:=rng.randf_range(-3.8,3.8)
				var offset:=rng.randf_range(16.5,24.0)
				var at:=point+tangent*along+side*sign_value*offset
				if _road_distance_xz(at)<14.0 or _inside_stand_buffer(at): continue
				var scale:=rng.randf_range(.72,1.55)
				var ground:=_visible_ground_height(at.x,at.z)
				var pose:=Transform3D(Basis(Vector3.UP,rng.randf_range(0.0,TAU)).scaled(Vector3(scale,scale*rng.randf_range(.55,.82),scale)),Vector3(at.x,ground+scale*.45,at.z))
				poses.append(pose)
				var palette: Array[Color]=[Color("567d3f"),Color("718a45"),Color("9a9b4e"),Color("3e6c43")]
				colors.append(palette[rng.randi_range(0,palette.size()-1)])
	# The existing spherical shrubs read as props; use compact textured foliage clumps.
	if poses.is_empty(): return
	var mesh := QuadMesh.new()
	mesh.size = Vector2.ONE
	var material := StandardMaterial3D.new()
	material.albedo_texture = preload("res://assets/textures/tree_baked.png")
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	material.alpha_scissor_threshold = 0.28
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	material.billboard_keep_scale = true
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_add_interlagos_multimesh(parent,"InterlagosTexturedLowFoliage",mesh,material,poses,colors)

func _add_interlagos_multimesh(parent: Node3D, label: String, mesh: Mesh, material: Material, poses: Array[Transform3D], colors: Array[Color]) -> void:
	if poses.is_empty(): return
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	multi.mesh = mesh
	multi.instance_count = poses.size()
	for i in poses.size():
		multi.set_instance_transform(i, poses[i])
		multi.set_instance_color(i, colors[i])
	var node := MultiMeshInstance3D.new()
	node.name = label
	node.multimesh = multi
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)

func _road_distance_xz(at: Vector3) -> float:
	var point := Vector2(at.x, at.z)
	var nearest := INF
	for i in points.size():
		var a := points[i]
		var b := points[(i + 1) % points.size()]
		var closest := Geometry2D.get_closest_point_to_segment(point, Vector2(a.x, a.z), Vector2(b.x, b.z))
		nearest = minf(nearest, point.distance_to(closest))
	return nearest

func _inside_stand_buffer(at: Vector3) -> bool:
	for footprint: Dictionary in interlagos_stand_footprints:
		var center: Vector3 = footprint.center
		var basis: Basis = footprint.basis
		var local := basis.inverse() * Vector3(at.x - center.x, 0.0, at.z - center.z)
		if absf(local.x) <= float(footprint.width) * 0.5 + 14.0 and local.z >= -13.5 and local.z <= 21.7:
			return true
	return false

func _crowd_footprint_is_clear(basis: Basis, center: Vector3, width: float) -> bool:
	var half_width := width * 0.5 + 2.5
	var min_z := -1.5
	var max_z := 9.7
	var corners: Array[Vector2] = [Vector2(-half_width, min_z), Vector2(half_width, min_z), Vector2(half_width, max_z), Vector2(-half_width, max_z)]
	var clearance := road_width * 0.5 + 8.0
	var inverse_basis := basis.inverse()
	for i in points.size():
		var road_a := inverse_basis * Vector3(points[i].x - center.x, 0.0, points[i].z - center.z)
		var road_b_point := points[(i + 1) % points.size()]
		var road_b := inverse_basis * Vector3(road_b_point.x - center.x, 0.0, road_b_point.z - center.z)
		var a2 := Vector2(road_a.x, road_a.z)
		var b2 := Vector2(road_b.x, road_b.z)
		if _inside_crowd_footprint(a2, half_width, min_z, max_z) or _inside_crowd_footprint(b2, half_width, min_z, max_z): return false
		for edge in corners.size():
			var edge_a := corners[edge]
			var edge_b := corners[(edge + 1) % corners.size()]
			if _segments_intersect_2d(a2, b2, edge_a, edge_b): return false
			var distance := minf(
				minf(a2.distance_to(Geometry2D.get_closest_point_to_segment(a2, edge_a, edge_b)), b2.distance_to(Geometry2D.get_closest_point_to_segment(b2, edge_a, edge_b))),
				minf(edge_a.distance_to(Geometry2D.get_closest_point_to_segment(edge_a, a2, b2)), edge_b.distance_to(Geometry2D.get_closest_point_to_segment(edge_b, a2, b2)))
			)
			if distance < clearance: return false
	return true

func _inside_crowd_footprint(point: Vector2, half_width: float, min_z: float, max_z: float) -> bool:
	return absf(point.x) <= half_width and point.y >= min_z and point.y <= max_z

func _segments_intersect_2d(a: Vector2, b: Vector2, c: Vector2, d: Vector2) -> bool:
	var ab := b - a
	var cd := d - c
	var denominator := ab.cross(cd)
	if absf(denominator) < 0.00001: return false
	var offset := c - a
	var along_track := offset.cross(cd) / denominator
	var along_edge := offset.cross(ab) / denominator
	return along_track >= 0.0 and along_track <= 1.0 and along_edge >= 0.0 and along_edge <= 1.0

func _visible_ground_height(x: float, z: float) -> float:
	var field_height := _terrain_mesh_height(x, z)
	if safe_join_extents.size() != points.size(): return field_height
	var at := Vector2(x, z)
	var nearest_distance := INF
	var nearest_segment := 0
	var nearest_fraction := 0.0
	var road_height := 0.0
	var closest_point := Vector2.ZERO
	for i in points.size():
		var a := points[i]
		var b := points[(i + 1) % points.size()]
		var a2 := Vector2(a.x, a.z)
		var b2 := Vector2(b.x, b.z)
		var closest := Geometry2D.get_closest_point_to_segment(at, a2, b2)
		var distance := at.distance_to(closest)
		if distance < nearest_distance:
			nearest_distance = distance
			nearest_segment = i
			closest_point = closest
			nearest_fraction = a2.distance_to(closest) / maxf(0.001, a2.distance_to(b2))
			road_height = lerpf(a.y, b.y, nearest_fraction)
	var next := (nearest_segment + 1) % points.size()
	var extent := lerpf(safe_join_extents[nearest_segment], safe_join_extents[next], nearest_fraction)
	if nearest_distance > extent: return field_height
	var outward := at - closest_point
	if outward.length_squared() < 0.0001: return field_height
	outward = outward.normalized()
	var far := closest_point + outward * extent
	var destination_height := _terrain_mesh_height(far.x, far.y)
	var t := clampf((nearest_distance - (road_width * 0.5 + 5.8)) / maxf(0.1, extent - (road_width * 0.5 + 5.8)), 0.0, 1.0)
	var graded_height := lerpf(road_height, destination_height, smoothstep(0.0, 1.0, t))
	return maxf(field_height, graded_height) + 0.04

func _nearest_centerline_index(anchor: Vector3) -> int:
	var nearest := 0
	var best_distance := INF
	for i in points.size():
		var distance := Vector2(points[i].x - anchor.x, points[i].z - anchor.z).length_squared()
		if distance < best_distance:
			best_distance = distance
			nearest = i
	return nearest

func _height_near_road(x: float, z: float) -> float:
	return _height_near_road_data(x, z).x

func _height_near_road_data(x: float, z: float) -> Vector2:
	var at := Vector2(x, z)
	var nearest_distance := INF
	var road_height := 0.0
	for i in points.size():
		var a3 := points[i]
		var b3 := points[(i + 1) % points.size()]
		var a := Vector2(a3.x, a3.z); var b := Vector2(b3.x, b3.z)
		var closest := Geometry2D.get_closest_point_to_segment(at, a, b)
		var distance := at.distance_to(closest)
		if distance < nearest_distance:
			nearest_distance = distance
			road_height = lerpf(a3.y, b3.y, a.distance_to(closest) / maxf(0.001, a.distance_to(b)))
	# In the terrain blend band, accumulate every nearby pass instead of letting
	# one nearest segment own the whole cell. The normalized soft minimum is
	# continuous as two close straights exchange distance and stays below both
	# road profiles, protecting elevated sections and runoff.
	if nearest_distance>24.0 and nearest_distance<180.0:
		var softness:=4.0
		var soft_height_sum:=0.0
		var weight_sum:=0.0
		for i in points.size():
			var a3:=points[i]
			var b3:=points[(i+1)%points.size()]
			var a:=Vector2(a3.x,a3.z); var b:=Vector2(b3.x,b3.z)
			var closest:=Geometry2D.get_closest_point_to_segment(at,a,b)
			var distance:=at.distance_to(closest)
			var gap:=distance-nearest_distance
			if gap>40.0: continue
			var weight:=exp(-gap*gap/(2.0*14.0*14.0))*(1.0-smoothstep(32.0,40.0,gap))
			var pass_height:=lerpf(a3.y,b3.y,a.distance_to(closest)/maxf(.001,a.distance_to(b)))
			weight_sum+=weight
			soft_height_sum+=weight*exp(-pass_height/softness)
		if weight_sum>0.0:
			var blended_height := -softness * log(soft_height_sum / weight_sum)
			road_height = lerpf(road_height, blended_height, smoothstep(24.0, 48.0, nearest_distance))
	# The continuous landscape stays below the asphalt and runoff inside a
	# protected corridor, then blends outward into the surrounding terrain.
	var terrain_blend := smoothstep(24.0, 180.0, nearest_distance)
	var height := lerpf(road_height - 2.5, -5.0 + terrain_noise.get_noise_2d(x, z) * 1.2, terrain_blend)
	return Vector2(height, nearest_distance)

func _build_graded_terrain(bounds: Rect2) -> void:
	terrain_noise.seed = 18463; terrain_noise.frequency = 0.008; terrain_noise.fractal_octaves = 3
	var padding := Vector2(170.0, 170.0)
	var area := Rect2(bounds.position - padding, bounds.size + padding * 2.0)
	var step_size := 8.0
	var nx := maxi(2, ceili(area.size.x / step_size)); var nz := maxi(2, ceili(area.size.y / step_size))
	terrain_area = area
	terrain_nx = nx
	terrain_nz = nz
	terrain_heights.resize((nx + 1) * (nz + 1))
	terrain_road_distances.resize((nx + 1) * (nz + 1))
	var tool := SurfaceTool.new(); tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for z in range(nz + 1):
		for x in range(nx + 1):
			var wx := area.position.x + area.size.x * float(x) / float(nx)
			var wz := area.position.y + area.size.y * float(z) / float(nz)
			var sample := _height_near_road_data(wx, wz)
			var sample_index := z * (nx + 1) + x
			terrain_heights[sample_index] = sample.x
			terrain_road_distances[sample_index] = sample.y
	_smooth_interlagos_terrain_heights()
	for z in range(nz + 1):
		for x in range(nx + 1):
			var wx := area.position.x + area.size.x * float(x) / float(nx)
			var wz := area.position.y + area.size.y * float(z) / float(nz)
			tool.add_vertex(Vector3(wx, terrain_heights[z * (nx + 1) + x], wz))
	for z in nz:
		for x in nx:
			var a := z * (nx + 1) + x
			for vertex: int in [a, a + 1, a + nx + 1, a + 1, a + nx + 2, a + nx + 1]: tool.add_index(vertex)
	tool.generate_normals()
	var mesh := tool.commit()
	var body := StaticBody3D.new(); body.name = "InterlagosGradedTerrain"; body.collision_layer = 1; body.collision_mask = 6; body.set_meta("surface", preload("res://resources/runoff.tres")); add_child(body)
	var visual := MeshInstance3D.new(); visual.name = "GradedLandscape"; visual.mesh = mesh
	visual.material_override=_interlagos_terrain_material()
	visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(visual)
	var collider := CollisionShape3D.new(); var concave := mesh.create_trimesh_shape(); concave.backface_collision = true; collider.shape = concave; body.add_child(collider)
	_build_runoff_grade_join()

func _smooth_interlagos_terrain_heights() -> void:
	var original := terrain_heights.duplicate()
	var source := terrain_heights.duplicate()
	var row_width := terrain_nx + 1
	for _pass in 4:
		var filtered := source.duplicate()
		for z in range(1, terrain_nz):
			for x in range(1, terrain_nx):
				var index := z * row_width + x
				var distance := terrain_road_distances[index]
				if distance <= 24.0:
					filtered[index] = original[index]
					continue
				var weighted_height := 0.0
				var weight_sum := 0.0
				for dz in range(-1, 2):
					for dx in range(-1, 2):
						var weight := 2.0 if dx == 0 and dz == 0 else (1.0 if dx == 0 or dz == 0 else 0.5)
						weighted_height += source[index + dz * row_width + dx] * weight
						weight_sum += weight
				var blend := smoothstep(16.0, 68.0, distance) * 0.82
				filtered[index] = clampf(lerpf(source[index], weighted_height / weight_sum, blend), original[index] - 0.65, original[index] + 0.65)
		source = filtered
	terrain_heights = source

func _interlagos_terrain_material() -> ShaderMaterial:
	var material:=ShaderMaterial.new()
	material.shader=preload("res://assets/shaders/interlagos_terrain.gdshader")
	return material

func _build_runoff_grade_join() -> void:
	# The first vertices match RacingTrack's runoff strip outer edge exactly:
	# road half-width + 0.8 m curb + 5 m shoulder. Each side then grades to
	# the continuous terrain while staying clear of other track reaches.
	var join_body := StaticBody3D.new()
	join_body.name = "InterlagosRunoffGradeJoin"
	join_body.collision_layer = 1
	join_body.collision_mask = 6
	join_body.set_meta("surface", preload("res://resources/runoff.tres"))
	add_child(join_body)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var row_steps := 12
	safe_join_extents.resize(points.size())
	for i in points.size(): safe_join_extents[i] = _safe_join_extent(i)
	for side_sign: float in [-1.0, 1.0]:
		var rows: Array[PackedVector3Array] = []
		for row in range(row_steps + 1): rows.append(PackedVector3Array())
		for i in points.size():
			var point := points[i]
			var tangent := (points[(i + 1) % points.size()] - points[posmod(i - 1, points.size())]).normalized()
			var side := tangent.cross(Vector3.UP)
			var edge := point + side * road_width * 0.5 * side_sign
			var outward := (edge - point).normalized()
			var runoff_edge := edge + outward * 5.8
			var centerline_offset := Vector2(runoff_edge.x - point.x, runoff_edge.z - point.z).length()
			var far_edge := runoff_edge + outward * maxf(0.1, safe_join_extents[i] - centerline_offset)
			var destination_height := _terrain_mesh_height(far_edge.x, far_edge.z)
			for row in range(row_steps + 1):
				var t := float(row) / float(row_steps)
				var position := runoff_edge.lerp(far_edge, t)
				var grade_height := lerpf(point.y, destination_height, smoothstep(0.0, 1.0, t))
				position.y = destination_height if row == row_steps else (maxf(grade_height, _terrain_mesh_height(position.x, position.z)) + 0.04 if row > 0 else point.y)
				rows[row].append(position)
		for row in row_steps:
			for i in points.size():
				var next := (i + 1) % points.size()
				var a := rows[row][i]
				var b := rows[row][next]
				var c := rows[row + 1][next]
				var d := rows[row + 1][i]
				var face_vertices := PackedVector3Array([a, b, c, a, c, d] if side_sign > 0.0 else [a, c, b, a, d, c])
				for vertex: Vector3 in face_vertices: tool.add_vertex(vertex)
	tool.generate_normals()
	var join_mesh := tool.commit()
	var visual := MeshInstance3D.new()
	visual.name = "RunoffGradeJoin"
	visual.mesh = join_mesh
	visual.material_override = _interlagos_terrain_material()
	visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	join_body.add_child(visual)
	var collider := CollisionShape3D.new()
	var join_shape := join_mesh.create_trimesh_shape()
	join_shape.backface_collision = true
	collider.shape = join_shape
	join_body.add_child(collider)

func _safe_join_extent(index: int) -> float:
	var nearest_other_track := INF
	var at := Vector2(points[index].x, points[index].z)
	for segment in points.size():
		var along_track := absf(distances[segment] - distances[index])
		along_track = minf(along_track, length_m - along_track)
		if along_track < 64.0: continue
		var a := points[segment]
		var b := points[(segment + 1) % points.size()]
		var closest := Geometry2D.get_closest_point_to_segment(at, Vector2(a.x, a.z), Vector2(b.x, b.z))
		nearest_other_track = minf(nearest_other_track, at.distance_to(closest))
	if is_inf(nearest_other_track): return 36.0
	# Leave a tenth of the nearest gap between graded reaches, without shrinking
	# below the outer edge of the runoff itself.
	return maxf(12.4, minf(36.0, nearest_other_track * 0.45))

func _terrain_mesh_height(x: float, z: float) -> float:
	var gx := clampf((x - terrain_area.position.x) / terrain_area.size.x * float(terrain_nx), 0.0, float(terrain_nx) - 0.0001)
	var gz := clampf((z - terrain_area.position.y) / terrain_area.size.y * float(terrain_nz), 0.0, float(terrain_nz) - 0.0001)
	var ix := floori(gx)
	var iz := floori(gz)
	var fx := gx - float(ix)
	var fz := gz - float(iz)
	var h00 := terrain_heights[iz * (terrain_nx + 1) + ix]
	var h10 := terrain_heights[iz * (terrain_nx + 1) + ix + 1]
	var h01 := terrain_heights[(iz + 1) * (terrain_nx + 1) + ix]
	var h11 := terrain_heights[(iz + 1) * (terrain_nx + 1) + ix + 1]
	# Match the terrain's actual two-triangle cell diagonal, not a bilinear estimate.
	if fx + fz <= 1.0:
		return h00 + fx * (h10 - h00) + fz * (h01 - h00)
	return h10 * (1.0 - fz) + h01 * (1.0 - fx) + h11 * (fx + fz - 1.0)


