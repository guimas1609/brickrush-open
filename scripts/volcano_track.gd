@tool
extends "res://scripts/cristo_track.gd"

const ASPHALT := Color("363b42")
const GUARD := Color("bac1c5")
const VOLCANO_STEEL := Color("5f6b73")
const LAVA := Color("ff4a16")
const VOLCANO_CONFIG := preload("res://scripts/volcano_config.gd")

const MAIN_STRAIGHT_LENGTH := 438.0
const CORNER_RADIUS := 80.0
const CORNER_TURN := -TAU / 3.0
const S_CURVE_AMPLITUDE := 18.0
const VOLCANO_SCENERY := preload("res://scripts/volcano_scenery.gd")

@export_range(24.0, 36.0, 1.0) var jump_ramp_length := 30.0
@export_range(1.0, 4.0, 0.1) var jump_ramp_height := 3.0
@export_range(8.0, 24.0, 1.0) var jump_gap_length := 16.0
@export_range(80.0, 120.0, 1.0) var jump_landing_length := 100.0
@export_range(20.0, 30.0, 1.0) var jump_landing_width := 24.0

var jump: Dictionary = {}
var jump_lip_index := 0
var jump_landing_index := 0
var jump_landing_end_index := 0
var sector_boundaries: Array[int] = []
var course_start := Vector3.ZERO
var curve1_start := Vector3.ZERO
var curve1_end := Vector3.ZERO
var curve2_start := Vector3.ZERO
var curve2_end := Vector3.ZERO
var curve3_start := Vector3.ZERO

func _configure_jump() -> void:
	jump = {
		"ramp_start": Vector3(-164.0, 4.0 + VOLCANO_CONFIG.TRACK_ELEVATION, 216.0),
		"direction": Vector3.RIGHT,
		"ramp_length": jump_ramp_length,
		"rise": jump_ramp_height,
		"gap_length": jump_gap_length,
		"landing_length": jump_landing_length,
		"landing_width": jump_landing_width,
		"approach_length": 80.0,
		"runout_length": 30.0,
		"exit_clearance": 80.0,
		"recovery_after": 12.0,
		"minimum_ai_speed": 42.0,
	}

func _jump_point(distance: float) -> Vector3:
	var start: Vector3 = jump.ramp_start
	var direction: Vector3 = jump.direction.normalized()
	var ramp_length: float = jump.ramp_length
	var gap_length: float = jump.gap_length
	var landing_length: float = jump.landing_length
	var runout_length: float = jump.runout_length
	var rise: float = jump.rise
	var height := 0.0
	if distance <= ramp_length:
		var ramp_fraction := clampf(distance / ramp_length, 0.0, 1.0)
		# Start tangent is level; the lip exits with a continuous 3 m / 30 m incline.
		height = rise * (2.0 * ramp_fraction * ramp_fraction - ramp_fraction * ramp_fraction * ramp_fraction)
	elif distance <= ramp_length + gap_length + landing_length:
		height = rise
	else:
		var runout := distance - ramp_length - gap_length - landing_length
		var runout_fraction := clampf(runout / runout_length, 0.0, 1.0)
		height = rise * (1.0 - 3.0 * runout_fraction * runout_fraction + 2.0 * runout_fraction * runout_fraction * runout_fraction)
	return start + direction * distance + Vector3.UP * height

func _rotate_horizontal(vector: Vector3, angle: float) -> Vector3:
	var cosine := cos(angle)
	var sine := sin(angle)
	return Vector3(vector.x * cosine - vector.z * sine, vector.y, vector.x * sine + vector.z * cosine)

func _append_straight(destination: Vector3) -> void:
	var start: Vector3 = points[-1]
	var distance := start.distance_to(destination)
	var steps := maxi(1, int(ceil(distance / 2.0)))
	for step in range(1, steps + 1):
		points.append(start.lerp(destination, float(step) / float(steps)))

func _append_s_curved_straight(direction: Vector3, amplitude: float) -> void:
	# Smooth side-to-side variation returns to the exact endpoint and tangent.
	# The envelope also brings curvature to zero at both joins with the R80 corners.
	var start: Vector3 = points[-1]
	var side := direction.normalized().cross(Vector3.UP).normalized()
	var steps := maxi(1, int(ceil(MAIN_STRAIGHT_LENGTH / 2.0)))
	for step in range(1, steps + 1):
		var fraction := float(step) / float(steps)
		var phase := TAU * fraction
		var envelope := sin(PI * fraction) * sin(PI * fraction)
		var offset := amplitude * 2.0 * envelope * sin(phase)
		points.append(start + direction.normalized() * (MAIN_STRAIGHT_LENGTH * fraction) + side * offset)

func _append_jump_path() -> void:
	var total_distance := float(jump.ramp_length) + float(jump.gap_length) + float(jump.landing_length) + float(jump.runout_length)
	var steps := int(ceil(total_distance / 2.0))
	for step in range(1, steps + 1):
		points.append(_jump_point(total_distance * float(step) / float(steps)))

func _append_circle_turn(start: Vector3, direction: Vector3) -> Vector3:
	# Analytic circle samples carry explicit entry and exit tangents; they cannot
	# tighten under an automatic spline fit. Every corner keeps the authored 80 m radius.
	var right := Vector3(direction.z, 0.0, -direction.x)
	var center := start + right * CORNER_RADIUS
	var radial := start - center
	var steps := maxi(1, int(ceil(CORNER_RADIUS * absf(CORNER_TURN) / 2.0)))
	for step in range(1, steps + 1):
		var angle := CORNER_TURN * float(step) / float(steps)
		points.append(center + _rotate_horizontal(radial, angle))
	return _rotate_horizontal(direction, CORNER_TURN).normalized()

func _build_points() -> void:
	segment_grid_ready = false
	_configure_jump()
	points.clear()
	road_width = 16.0
	var direction := Vector3.RIGHT
	course_start = jump.ramp_start - direction * float(jump.approach_length)
	curve1_start = course_start + direction * MAIN_STRAIGHT_LENGTH
	points.append(course_start)
	_append_straight(jump.ramp_start)
	_append_jump_path()
	var jump_runout_end: Vector3 = _jump_point(float(jump.ramp_length) + float(jump.gap_length) + float(jump.landing_length) + float(jump.runout_length))
	assert(jump_runout_end.distance_to(curve1_start) >= float(jump.exit_clearance), "Salto sem reta de saída mínima")
	_append_straight(curve1_start)
	direction = _append_circle_turn(curve1_start, direction)
	curve1_end = points[-1]
	curve2_start = curve1_end + direction * MAIN_STRAIGHT_LENGTH
	_append_s_curved_straight(direction, S_CURVE_AMPLITUDE)
	direction = _append_circle_turn(curve2_start, direction)
	curve2_end = points[-1]
	curve3_start = curve2_end + direction * MAIN_STRAIGHT_LENGTH
	_append_s_curved_straight(direction, -S_CURVE_AMPLITUDE)
	direction = _append_circle_turn(curve3_start, direction)
	if points[-1].distance_to(course_start) < 0.01:
		points.resize(points.size() - 1)
	_build_road_frames()
	jump_lip_index = nearest_index(_jump_point(jump.ramp_length))
	jump_landing_index = nearest_index(_jump_point(jump.ramp_length + jump.gap_length))
	jump_landing_end_index = nearest_index(_jump_point(jump.ramp_length + jump.gap_length + jump.landing_length))
	sector_boundaries = [
		nearest_index(curve1_start),
		nearest_index(curve1_end),
		nearest_index(curve2_start),
		nearest_index(curve2_end),
		nearest_index(curve3_start),
	]

func _build_road_frames() -> void:
	road_sides.resize(points.size())
	distances.resize(points.size())
	var traveled := 0.0
	for i in points.size():
		distances[i] = traveled
		traveled += points[i].distance_to(points[(i + 1) % points.size()])
	length_m = traveled
	for i in points.size():
		var tangent := (points[(i + 1) % points.size()] - points[posmod(i - 1, points.size())]).normalized()
		road_sides[i] = tangent.cross(Vector3.UP).normalized()

func nearest_index(at: Vector3) -> int:
	var best := INF
	var result := 0
	for i in points.size():
		var distance := at.distance_squared_to(points[i])
		if distance < best:
			best = distance
			result = i
	return result

func road_transform(index: int) -> Transform3D:
	index = posmod(index, points.size())
	var tangent := (points[(index + 1) % points.size()] - points[posmod(index - 1, points.size())]).normalized()
	return Transform3D(Basis.looking_at(tangent), points[index] + Vector3.UP * 0.82)

func spawn_transform() -> Transform3D:
	return road_transform(0)

func sector_name(index: int) -> String:
	if index < sector_boundaries[0]: return "RETA DO SALTO"
	if index < sector_boundaries[1]: return "ARCO CONTÍNUO · LESTE"
	if index < sector_boundaries[2]: return "S SUAVE · DIAGONAL"
	if index < sector_boundaries[3]: return "ARCO CONTÍNUO · NORTE"
	if index < sector_boundaries[4]: return "S SUAVE · OESTE"
	return "CURVA DE FECHAMENTO"

func sector_color(index: int) -> Color:
	if index <= jump_landing_end_index: return Color("ff7445")
	return Color("ffb343") if index < sector_boundaries[2] else Color("dd5436")

func checkpoint_width() -> float:
	return road_width + 2.0

func _jump_longitudinal(at: Vector3) -> float:
	var start: Vector3 = jump.ramp_start
	var direction: Vector3 = jump.direction.normalized()
	return Vector2(at.x - start.x, at.z - start.z).dot(Vector2(direction.x, direction.z))

func _jump_lateral(at: Vector3) -> float:
	var start: Vector3 = jump.ramp_start
	var direction: Vector3 = jump.direction.normalized()
	var delta := Vector2(at.x - start.x, at.z - start.z)
	var flat_direction := Vector2(direction.x, direction.z)
	return absf(delta.x * flat_direction.y - delta.y * flat_direction.x)

func _is_jump_gap(at: Vector3) -> bool:
	var from_lip: float = jump.ramp_length
	var until_landing: float = from_lip + jump.gap_length
	return _jump_longitudinal(at) >= from_lip and _jump_longitudinal(at) <= until_landing and _jump_lateral(at) <= road_width * 0.5 + 1.0

func _is_landing_surface(at: Vector3) -> bool:
	var from_landing: float = jump.ramp_length + jump.gap_length
	var until_landing: float = from_landing + jump.landing_length
	return _jump_longitudinal(at) >= from_landing and _jump_longitudinal(at) <= until_landing and _jump_lateral(at) <= jump.landing_width * 0.5

func _is_jump_launch_ramp(at: Vector3) -> bool:
	return _jump_longitudinal(at) >= 0.0 and _jump_longitudinal(at) <= float(jump.ramp_length) and _jump_lateral(at) <= road_width * 0.5

func generate() -> void:
	_build_points()
	batches.clear()
	var old := get_node_or_null("Generated")
	if old:
		remove_child(old)
		old.queue_free()
	var root := Node3D.new(); root.name = "Generated"; add_child(root)
	var ground := RacingGeometry.static_box(root, Vector3(1800, 2, 1800), Vector3(0, -3, 0), Color("282e32"))
	ground.set_meta("surface", preload("res://resources/runoff.tres"))
	var road := SurfaceTool.new(); road.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in points.size():
		var j := (i + 1) % points.size()
		var a: Vector3 = points[i]; var b: Vector3 = points[j]
		var midpoint := (a + b) * 0.5
		if _is_jump_gap(midpoint) or _is_landing_surface(midpoint): continue
		var side_a: Vector3 = road_sides[i]; var side_b: Vector3 = road_sides[j]
		_quad(road, a - side_a * 8, a + side_a * 8, b + side_b * 8, b - side_b * 8, Color.WHITE, distances[i], distances[j] if j > i else length_m)
		for sign_value in [-1.0, 1.0]:
			var edge_a: Vector3 = a + side_a * 8.3 * sign_value
			var edge_b: Vector3 = b + side_b * 8.3 * sign_value
			var wall := RacingGeometry.static_box(root, Vector3(0.55, 0.8, edge_a.distance_to(edge_b) + 0.4), (edge_a + edge_b) * 0.5 + Vector3.UP * 0.56, GUARD if i % 5 < 3 else VOLCANO_STEEL)
			wall.basis = Basis.looking_at(b - a)
			var wall_mesh := (wall.get_child(0) as MeshInstance3D).mesh as BoxMesh
			wall_mesh.size.z = edge_a.distance_to(edge_b) - 0.01
			beam(root, edge_a - Vector3.UP * 1.5, edge_b - Vector3.UP * 1.5, 0.48, VOLCANO_STEEL)
			if i % 4 == 0:
				beam(root, edge_a - Vector3.UP * 1.5, edge_a + Vector3.UP * 0.95, 0.28, VOLCANO_STEEL)
				beam(root, edge_b - Vector3.UP * 1.5, edge_b + Vector3.UP * 0.95, 0.28, VOLCANO_STEEL)
	_add_strip(root, road, "Asphalt", preload("res://resources/asphalt.tres"))
	var asphalt_body := root.get_node("Asphalt") as StaticBody3D
	var asphalt_visual := asphalt_body.get_child(0) as MeshInstance3D
	asphalt_visual.material_override = preload("res://scripts/cristo_art.gd").new().road_material()
	var volcanic_road := asphalt_visual.material_override as ShaderMaterial
	volcanic_road.set_shader_parameter("volcanic_edges", true)
	if asphalt_body.has_meta("surface"): asphalt_body.set_meta("surface", preload("res://resources/asphalt.tres"))
	volcanic_road.set_shader_parameter("jump_fire", true)
	_build_landing_deck(root, volcanic_road)
	var landing_gate: Vector3 = _jump_point(float(jump.ramp_length) + float(jump.gap_length) + float(jump.landing_length) + float(jump.runout_length) + float(jump.recovery_after))
	var gate_positions: Array[Vector3] = [course_start, landing_gate, curve1_end, curve2_end, curve3_start]
	for gate_index in gate_positions.size():
		var idx := nearest_index(gate_positions[gate_index])
		var direction := (points[(idx + 1) % points.size()] - points[posmod(idx - 1, points.size())]).normalized()
		_make_gate(root, gate_index, points[idx] + Vector3.UP * 2, direction)
	for i in range(16):
		var at := points[0] + road_sides[0] * (float(i) - 7.5) + Vector3.UP * 0.035
		brick(root, at, Vector3(0.95, 0.04, 0.8), Color.WHITE if i % 2 == 0 else Color("15181d"), atan2(-road_sides[0].x, -road_sides[0].z))
	var scenery := VOLCANO_SCENERY.new()
	scenery.build(self, root)
	set_meta("trackside_scenery_profile", scenery)
	_build_volcano(root, scenery)
	_build_lava_channels(root, scenery)
	_flush(root)
	preload("res://scripts/trackside_crowd_distribution.gd").populate(self, self, 250.0, [Color("dd6d37"), Color("e5bb55"), Color("343f48")])


func _build_landing_deck(root: Node3D, road_material: ShaderMaterial) -> void:
	var start_distance: float = jump.ramp_length + jump.gap_length
	var center_distance: float = start_distance + jump.landing_length * 0.5
	var deck_pose: Vector3 = _jump_point(center_distance)
	var jump_direction: Vector3 = jump.direction
	var deck := RacingGeometry.static_box(root, Vector3(jump.landing_width, 0.8, jump.landing_length), deck_pose - Vector3.UP * 0.4, Color("44484b"))
	deck.basis = Basis.looking_at(jump_direction, Vector3.UP)
	(deck.get_child(0) as MeshInstance3D).material_override = road_material
	deck.set_meta("surface", preload("res://resources/asphalt.tres"))
	for side in [-1.0, 1.0]:
		var lateral: Vector3 = jump_direction.normalized().cross(Vector3.UP) * side * (road_width * 0.5 + 0.3)
		var rail := RacingGeometry.static_box(root, Vector3(0.65, 1.1, jump.landing_length + 0.4), deck_pose + lateral + Vector3.UP * 0.52, GUARD)
		rail.basis = Basis.looking_at(jump_direction, Vector3.UP)
		beam(root, deck_pose + lateral - Vector3.UP * 1.5 - jump_direction * jump.landing_length * 0.5, deck_pose + lateral - Vector3.UP * 1.5 + jump_direction * jump.landing_length * 0.5, 0.65, VOLCANO_STEEL)
	for step in range(0, int(jump.landing_length), 16):
		var point: Vector3 = _jump_point(start_distance + float(step))
		var side_vector: Vector3 = jump_direction.normalized().cross(Vector3.UP)
		for side in [-1.0, 1.0]:
			var top: Vector3 = point + side_vector * side * (road_width * 0.5 + 0.3) - Vector3.UP * 1.5
			beam(root, Vector3(top.x, -2.0, top.z), top, 0.95, VOLCANO_STEEL)

func _build_volcano(root: Node3D, scenery: RefCounted) -> void:
	var scene := load("res://arquivos para mapa novo/vulcao_em_erupcao_-_erupting_volcano.glb") as PackedScene
	if scene:
		var volcano := scene.instantiate() as Node3D
		volcano.name = "VolcanoLandmark"
		var bounds := _scene_bounds(volcano, Transform3D.IDENTITY)
		if bounds.size.length() > 0.01:
			var width := maxf(bounds.size.x, bounds.size.z)
			var scale_factor := VOLCANO_CONFIG.VOLCANO_WIDTH / maxf(width, 0.01)
			volcano.scale = Vector3.ONE * scale_factor
			var center_x := VOLCANO_CONFIG.VOLCANO_CENTER.x - bounds.get_center().x * scale_factor
			var center_z := VOLCANO_CONFIG.VOLCANO_CENTER.y - bounds.get_center().z * scale_factor
			volcano.position = Vector3(center_x, float(scenery.call("ground_height", center_x, center_z)) - bounds.position.y * scale_factor, center_z)
			volcano.set_meta("source_bounds", bounds.size)
			volcano.set_meta("source_center", bounds.get_center())
			volcano.set_meta("target_width", VOLCANO_CONFIG.VOLCANO_WIDTH)
		root.add_child(volcano)

func _scene_bounds(node: Node, parent_transform: Transform3D) -> AABB:
	var combined := AABB()
	var has_bounds := false
	var local_transform := parent_transform
	if node is Node3D:
		local_transform = parent_transform * (node as Node3D).transform
	if node is MeshInstance3D and (node as MeshInstance3D).mesh:
		var bounds: AABB = local_transform * (node as MeshInstance3D).mesh.get_aabb()
		combined = bounds
		has_bounds = true
	for child in node.get_children():
		var child_bounds: AABB = _scene_bounds(child, local_transform)
		if child_bounds.size.length() <= 0.001: continue
		if has_bounds: combined = combined.merge(child_bounds)
		else: combined = child_bounds; has_bounds = true
	return combined if has_bounds else AABB()

func _build_lava_channels(root: Node3D, scenery: RefCounted) -> void:
	var lava_scene := load("res://arquivos para mapa novo/low_poly_lava.glb") as PackedScene
	var lava_probe := lava_scene.instantiate() as Node3D if lava_scene else null
	var lava_bounds := _scene_bounds(lava_probe, Transform3D.IDENTITY) if lava_probe else AABB()
	if lava_probe: lava_probe.free()
	var channel_positions: Array[Vector3] = []
	for i in range(8):
		var angle := TAU * float(i) / 8.0
		var radius := VOLCANO_CONFIG.VOLCANO_WIDTH * 0.5 + 15.0
		var at := Vector3(VOLCANO_CONFIG.VOLCANO_CENTER.x + cos(angle) * radius, 0, VOLCANO_CONFIG.VOLCANO_CENTER.y + sin(angle) * radius)
		var clearance := INF
		for point in points:
			clearance = minf(clearance, Vector2(point.x - at.x, point.z - at.z).length())
		if clearance < 24.0: continue
		at.y = float(scenery.call("ground_height", at.x, at.z)) + 0.25
		channel_positions.append(at)
		if lava_scene:
			var lava := lava_scene.instantiate() as Node3D
			var longest := maxf(lava_bounds.size.x, lava_bounds.size.z)
			var shortest := maxf(minf(lava_bounds.size.x, lava_bounds.size.z), 0.01)
			var xz_scale := 16.0 / maxf(longest, 0.01)
			var thin_scale := 3.0 / shortest
			lava.scale = Vector3(xz_scale, 1.5 / maxf(lava_bounds.size.y, 0.01), xz_scale)
			if lava_bounds.size.x < lava_bounds.size.z:
				lava.scale.x = thin_scale
			else:
				lava.scale.z = thin_scale
			lava.rotation.y = -angle
			lava.position = at - lava.rotation * (lava.scale * lava_bounds.get_center())
			lava.set_meta("source_bounds", lava_bounds.size)
			lava.set_meta("target_footprint", Vector2(3.0, 16.0))
			root.add_child(lava)
		else:
			RacingGeometry.box(root, Vector3(3, 0.25, 16), at, LAVA)
	set_meta("lava_channel_positions", channel_positions)

func is_jump_approach(index: int) -> bool:
	var ramp_index := nearest_index(jump.ramp_start)
	var distance_to_ramp := fposmod(distances[ramp_index] - distances[posmod(index, points.size())], length_m)
	return distance_to_ramp <= float(jump.approach_length) + 1.0

func jump_target_speed() -> float:
	return float(jump.minimum_ai_speed)

func is_jump_zone(at: Vector3) -> bool:
	var longitudinal := _jump_longitudinal(at)
	var through_landing := float(jump.ramp_length) + float(jump.gap_length) + float(jump.landing_length)
	return longitudinal >= 0.0 and longitudinal <= through_landing + float(jump.runout_length) and _jump_lateral(at) <= float(jump.landing_width) * 0.5 + 8.0

func recovery_index(_at: Vector3) -> int:
	var safe_distance := float(jump.ramp_length) + float(jump.gap_length) + float(jump.landing_length) + float(jump.runout_length) + float(jump.recovery_after)
	return nearest_index(_jump_point(safe_distance))

func minimum_s_curve_radius() -> float:
	var minimum := INF
	for section in [[sector_boundaries[1], sector_boundaries[2]], [sector_boundaries[3], sector_boundaries[4]]]:
		for index in range(int(section[0]) + 1, int(section[1])):
			var a := Vector2(points[index - 1].x, points[index - 1].z)
			var b := Vector2(points[index].x, points[index].z)
			var c := Vector2(points[(index + 1) % points.size()].x, points[(index + 1) % points.size()].z)
			var twice_area := absf((b - a).cross(c - a))
			if twice_area <= 0.000001: continue
			var radius := a.distance_to(b) * b.distance_to(c) * c.distance_to(a) / (2.0 * twice_area)
			minimum = minf(minimum, radius)
	return minimum

func supports_reverse() -> bool:
	return false
