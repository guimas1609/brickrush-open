extends SceneTree

const Terrain = preload("res://scripts/egypt_desert_terrain.gd")
const Layout = preload("res://scripts/egypt_layout.gd")

func _initialize() -> void:
	var points := Layout.centerline()
	var terrain := Terrain.build(points, null, Layout.monuments())
	var arrays := terrain.mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var samples := 0
	var max_road_height := 0.0
	for i in points.size():
		var direction := (points[(i + 1) % points.size()] - points[posmod(i - 1, points.size())]).normalized()
		var side := direction.cross(Vector3.UP)
		for offset: float in [-22.0, -7.5, 0.0, 7.5, 22.0]:
			var point := points[i] + side * offset
			var height := sample_height(vertices, Vector2(point.x, point.z))
			max_road_height = maxf(max_road_height, absf(height - Terrain.FLOOR))
			samples += 1
	assert(max_road_height < 0.005, "Terrain must stay flat at road, curbs and palm apron.")
	for monument in Layout.monuments():
		for angle in range(16):
			var position: Vector2 = monument.at + Vector2.from_angle(float(angle) * TAU / 16.0) * float(monument.radius)
			assert(absf(sample_height(vertices, position) - Terrain.FLOOR) < 0.005, "Monument foundation must remain flat.")
	for normal in normals:
		assert(normal.y > 0.0, "Dune normals must face up.")
	print("TERRAIN_CLEARANCE_OK road_samples=", samples, " max_deviation_m=", max_road_height, " monument_samples=64 vertices=", vertices.size(), " triangles=", arrays[Mesh.ARRAY_INDEX].size() / 3)
	terrain.free()
	quit()

# Interpolate the actual rendered triangles, including cells at apron boundaries.
func sample_height(vertices: PackedVector3Array, point: Vector2) -> float:
	var cell := (point + Vector2.ONE * Terrain.EXTENT) * float(Terrain.CELLS) / (2.0 * Terrain.EXTENT)
	var x := int(floor(cell.x))
	var z := int(floor(cell.y))
	var u := cell.x - x
	var v := cell.y - z
	var a := z * (Terrain.CELLS + 1) + x
	var h00 := vertices[a].y
	var h10 := vertices[a + 1].y
	var h01 := vertices[a + Terrain.CELLS + 1].y
	var h11 := vertices[a + Terrain.CELLS + 2].y
	if u + v <= 1.0:
		return h00 * (1.0 - u - v) + h10 * u + h01 * v
	return h11 * (u + v - 1.0) + h10 * (1.0 - v) + h01 * (1.0 - u)
