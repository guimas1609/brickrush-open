@tool
class_name RacingTrack
extends Node3D

signal checkpoint_crossed(index: int, forward: bool)
signal checkpoint_crossed_by(vehicle: RacingCar, index: int, forward: bool)

@export_tool_button("Gerar circuito editável") var generate_button: Callable = generate
@export var road_width: float = 12.0
@export var include_default_landmarks := true
@export var safe_tree_clearance := false
var points: PackedVector3Array = PackedVector3Array()
var length_m: float = 0.0
const SEGMENT_CELL_SIZE := 32.0
var segment_grid: Dictionary = {}
var segment_grid_ready := false
var reverse_enabled := false

func nearest_index(at: Vector3) -> int:
	var closest := 0
	var best := INF
	for i in range(points.size()):
		var distance := at.distance_squared_to(points[i])
		if distance < best: best = distance; closest = i
	return closest

func enable_reverse() -> void:
	if reverse_enabled or points.is_empty(): return
	var start := nearest_index(spawn_transform().origin)
	var original := points.duplicate()
	var finish_gate := get_node_or_null("Generated/Checkpoint0") as Node3D
	var anchor := nearest_index(finish_gate.global_position) if finish_gate else start
	var distance := 0.0
	while distance < 30.0:
		var next := (anchor + 1) % original.size()
		distance += original[anchor].distance_to(original[next])
		anchor = next
	for i in range(points.size()):
		points[i] = original[posmod(start + anchor - i, points.size())]
	# Rio keeps banking frames separately from the center line.
	if "road_sides" in self:
		var sides: PackedVector3Array = get("road_sides")
		var original_sides := sides.duplicate()
		for i in range(sides.size()): sides[i] = -original_sides[posmod(start + anchor - i, sides.size())]
		set("road_sides", sides)
	if "distances" in self:
		var distance_table := PackedFloat32Array(); distance_table.resize(points.size())
		var traveled := 0.0
		for i in range(points.size()):
			distance_table[i] = traveled
			traveled += points[i].distance_to(points[(i + 1) % points.size()])
		set("distances", distance_table)
	if "spiral_entry" in self and "spiral_exit" in self:
		var old_entry: int = get("spiral_entry")
		var old_exit: int = get("spiral_exit")
		set("spiral_entry", posmod(start + anchor - old_exit, points.size()))
		set("spiral_exit", posmod(start + anchor - old_entry, points.size()))
	for gate in get_node("Generated").get_children():
		if gate is Area3D and gate.has_meta("index") and gate.has_meta("direction"):
			var index := int(gate.get_meta("index"))
			gate.set_meta("index", posmod(5 - index, 5))
			var direction: Vector3 = gate.get_meta("direction")
			gate.set_meta("direction", -direction)
	segment_grid_ready = false
	reverse_enabled = true

func _ready() -> void:
	_build_points()
	if not has_node("Generated"):
		generate()
	elif not Engine.is_editor_hint():
		_connect_gates()

func _build_points() -> void:
	segment_grid_ready = false
	points.clear()
	length_m = 0
	# Two unequal-radius ends linked by long straights; starting northbound.
	for i: int in range(49):
		var angle := PI + PI * float(i) / 48.0
		points.append(Vector3(cos(angle) * 43.0, 0, -75.0 + sin(angle) * 43.0))
	for i: int in range(1, 25):
		points.append(Vector3(43.0, 0, lerpf(-75.0, 75.0, float(i) / 24.0)))
	for i: int in range(1, 49):
		var angle := PI * float(i) / 48.0
		points.append(Vector3(cos(angle) * 43.0, 0, 75.0 + sin(angle) * 54.0))
	for i: int in range(1, 24):
		points.append(Vector3(-43.0, 0, lerpf(75.0, -75.0, float(i) / 24.0)))
	for i: int in range(points.size()):
		length_m += points[i].distance_to(points[(i + 1) % points.size()])

func spawn_transform() -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(-43, 0.82, -20))

func generate() -> void:
	_build_points()
	var previous := get_node_or_null("Generated")
	if previous:
		remove_child(previous)
		previous.queue_free()
	var root := Node3D.new()
	root.name = "Generated"
	add_child(root)
	var ground := RacingGeometry.static_box(root, Vector3(240, 0.5, 340), Vector3(0, -0.28, 0), Color("73856c"))
	ground.set_meta("surface", preload("res://resources/runoff.tres"))
	(ground.get_child(0) as MeshInstance3D).material_override = CircuitArt.surface(1)
	var concrete := CircuitArt.surface(3)
	# A single indexed strip provides continuous road collision, without box seams.
	var road := SurfaceTool.new()
	road.begin(Mesh.PRIMITIVE_TRIANGLES)
	var curb := SurfaceTool.new()
	curb.begin(Mesh.PRIMITIVE_TRIANGLES)
	var shoulders := SurfaceTool.new()
	shoulders.begin(Mesh.PRIMITIVE_TRIANGLES)
	var left_edges: PackedVector3Array = PackedVector3Array()
	var right_edges: PackedVector3Array = PackedVector3Array()
	for i: int in range(points.size()):
		var tangent := (points[(i + 1) % points.size()] - points[(i - 1 + points.size()) % points.size()]).normalized()
		var side := tangent.cross(Vector3.UP)
		left_edges.append(points[i] - side * road_width * 0.5)
		right_edges.append(points[i] + side * road_width * 0.5)
	var road_distance: float = 0.0
	for i: int in range(points.size()):
		var j := (i + 1) % points.size()
		var next_distance := road_distance + points[i].distance_to(points[j])
		_quad(road, left_edges[i], right_edges[i], right_edges[j], left_edges[j], Color.WHITE, road_distance, next_distance)
		road_distance = next_distance
		for sign_value: float in [-1.0, 1.0]:
			var edge_a := left_edges[i] if sign_value < 0 else right_edges[i]
			var edge_b := left_edges[j] if sign_value < 0 else right_edges[j]
			var outward_a := (edge_a - points[i]).normalized()
			var outward_b := (edge_b - points[j]).normalized()
			var outside_a := edge_a + outward_a * 0.8
			var outside_b := edge_b + outward_b * 0.8
			_quad(curb, edge_a + Vector3.UP * 0.025, outside_a + Vector3.UP * 0.025, outside_b + Vector3.UP * 0.025, edge_b + Vector3.UP * 0.025, Color("e85a4e") if i % 2 == 0 else Color("e7e4d9"))
			_quad(shoulders, outside_a, outside_a + outward_a * 5.0, outside_b + outward_b * 5.0, outside_b, Color("a69a7b"))
			var center := (edge_a + edge_b) * 0.5 + (outward_a + outward_b).normalized() * 6.0
			var barrier := RacingGeometry.static_box(root, Vector3(0.55, 1.1, edge_a.distance_to(edge_b) + 0.3), center + Vector3.UP * 0.55, Color("d8e0de") if i % 4 < 2 else Color("184b65"))
			barrier.set_meta("prototype_track_barrier", true)
			barrier.rotation.y = atan2((edge_b - edge_a).x, (edge_b - edge_a).z)
			(barrier.get_child(0) as MeshInstance3D).material_override = concrete
	_add_strip(root, road, "Asphalt", preload("res://resources/asphalt.tres"))
	_add_strip(root, curb, "Curbs", preload("res://resources/curb.tres"))
	_add_strip(root, shoulders, "Runoff", preload("res://resources/runoff.tres"))
	# Start/finish lies on the left straight, before checkpoint 1.
	for i: int in range(12):
		for row: int in range(2):
			RacingGeometry.box(root, Vector3(1, 0.015, 0.65), Vector3(-48.5 + i, 0.02, -30.0 + row * 0.65), Color.WHITE if (i + row) % 2 == 0 else Color("17222d"))
	_make_gate(root, 0, Vector3(-43, 2, -30), Vector3.FORWARD)
	for pair: Array in [[1, 24], [2, 60], [3, 96], [4, 120]]:
		var index: int = pair[1]
		_make_gate(root, pair[0], points[index] + Vector3.UP * 2, (points[(index + 1) % points.size()] - points[index]).normalized())
	CircuitArt.scenery(root, points, road_width, include_default_landmarks, safe_tree_clearance)
	if Engine.is_editor_hint():
		_set_owners(root, get_tree().edited_scene_root)

func _quad(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color, from_m: float = 0.0, to_m: float = 1.0) -> void:
	var vertices: Array[Vector3] = [a, c, b, a, d, c]
	var uvs: Array[Vector2] = [Vector2(0, from_m), Vector2(1, to_m), Vector2(1, from_m), Vector2(0, from_m), Vector2(0, to_m), Vector2(1, to_m)]
	for i: int in range(6):
		tool.set_color(color)
		tool.set_normal(Vector3.UP)
		tool.set_uv(uvs[i])
		tool.add_vertex(vertices[i])

func _add_strip(root: Node3D, tool: SurfaceTool, label: String, surface: SurfaceConfig) -> void:
	tool.generate_tangents()
	var mesh := tool.commit()
	var body := StaticBody3D.new()
	body.name = label
	body.collision_layer = 1
	body.collision_mask = 6
	body.set_meta("surface", surface)
	root.add_child(body)
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var kind := 0 if label == "Asphalt" else (4 if label == "Curbs" else 2)
	var mat := CircuitArt.surface(kind)
	visual.material_override = mat
	body.add_child(visual)
	var collision := CollisionShape3D.new()
	var shape := mesh.create_trimesh_shape()
	# Both strip edges can have opposite winding; rays must hit either side.
	shape.backface_collision = true
	collision.shape = shape
	body.add_child(collision)

func checkpoint_width() -> float:
	return road_width + 1.6

func _make_gate(root: Node3D, index: int, at: Vector3, direction: Vector3) -> void:
	var gate := Area3D.new()
	gate.name = "Checkpoint%d" % index
	gate.position = at
	gate.rotation.y = atan2(-direction.x, -direction.z)
	gate.collision_layer = 0
	gate.collision_mask = 2
	gate.set_meta("index", index)
	gate.set_meta("direction", direction)
	root.add_child(gate)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(checkpoint_width(), 5, 1.5)
	collision.shape = shape
	gate.add_child(collision)
	if not Engine.is_editor_hint():
		gate.body_entered.connect(_gate_entered.bind(gate))

func _connect_gates() -> void:
	for gate: Node in get_node("Generated").get_children():
		if gate is Area3D:
			gate.body_entered.connect(_gate_entered.bind(gate))

func _gate_entered(body: Node3D, gate: Area3D) -> void:
	if body is RacingCar:
		var forward: bool = body.linear_velocity.dot(gate.get_meta("direction")) > 1.0
		checkpoint_crossed_by.emit(body,gate.get_meta("index"),forward)
		checkpoint_crossed.emit(gate.get_meta("index"),forward)

func _set_owners(node: Node, scene_root: Node) -> void:
	node.owner = scene_root
	for child: Node in node.get_children():
		_set_owners(child, scene_root)

func _build_segment_grid() -> void:
	segment_grid.clear()
	var margin := road_width * 0.5 + 0.8
	for i in points.size():
		var a := points[i]
		var b := points[(i + 1) % points.size()]
		var min_x := floori((minf(a.x, b.x) - margin) / SEGMENT_CELL_SIZE)
		var max_x := floori((maxf(a.x, b.x) + margin) / SEGMENT_CELL_SIZE)
		var min_z := floori((minf(a.z, b.z) - margin) / SEGMENT_CELL_SIZE)
		var max_z := floori((maxf(a.z, b.z) + margin) / SEGMENT_CELL_SIZE)
		for x in range(min_x, max_x + 1):
			for z in range(min_z, max_z + 1):
				var key := Vector2i(x, z)
				if not segment_grid.has(key): segment_grid[key] = []
				segment_grid[key].append(i)
	segment_grid_ready = true

func _candidate_segments(at: Vector3) -> Array:
	if not segment_grid_ready: _build_segment_grid()
	var key := Vector2i(floori(at.x / SEGMENT_CELL_SIZE), floori(at.z / SEGMENT_CELL_SIZE))
	return segment_grid.get(key, [])

func is_on_circuit(at: Vector3) -> bool:
	var position_2d := Vector2(at.x, at.z)
	for i: int in _candidate_segments(at):
		var a := Vector2(points[i].x, points[i].z)
		var next := points[(i + 1) % points.size()]
		var b := Vector2(next.x, next.z)
		if Geometry2D.get_closest_point_to_segment(position_2d, a, b).distance_to(position_2d) <= road_width * 0.5 + 0.8:
			return true
	return false
