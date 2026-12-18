extends RefCounted

# Continuous scenery, with a flat apron around the existing driveable surface.
# Heights are baked once; there is no per-frame terrain work.
const CELLS := 224
const EXTENT := 1100.0
const FLOOR := -0.115
const ROAD_APRON := 32.0
const ROAD_BLEND_END := 78.0

static func build(points: PackedVector3Array, material: Material, monuments: Array[Dictionary]) -> MeshInstance3D:
	var noise := FastNoiseLite.new()
	noise.seed = 23052
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.0035
	noise.fractal_octaves = 3
	noise.fractal_gain = 0.4
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(0)
	var stride := CELLS + 1
	for z in range(stride):
		for x in range(stride):
			var p := Vector2(lerpf(-EXTENT, EXTENT, float(x) / CELLS), lerpf(-EXTENT, EXTENT, float(z) / CELLS))
			var apron := 1.0
			# Only vertices near the circuit need its exact distance mask.
			if absf(p.x) < 400.0 and absf(p.y) < 400.0:
				var distance := INF
				for i in range(0, points.size(), 8):
					var a := Vector2(points[i].x, points[i].z)
					var b3 := points[(i + 8) % points.size()]
					var nearest := Geometry2D.get_closest_point_to_segment(p, a, Vector2(b3.x, b3.z))
					distance = minf(distance, p.distance_to(nearest))
				apron = smoothstep(ROAD_APRON, ROAD_BLEND_END, distance)
				for monument in monuments:
					var clearance := p.distance_to(monument.at) - float(monument.radius)
					apron *= smoothstep(12.0, 42.0, clearance)
			var warp := noise.get_noise_2d(p.x, p.y)
			apron *= smoothstep(23.0,43.0,p.distance_to(EgyptLayout.OASIS_SITE))
			var phase := p.x * 0.025 + p.y * 0.014 + warp * 3.6
			var ridge := pow(0.5 + 0.5 * sin(phase), 2.0)
			var secondary := 0.5 + 0.5 * sin(p.y * 0.021 - p.x * 0.008 + warp * 2.0)
			var exterior := smoothstep(260.0, 500.0, p.length())
			# Broad low valleys expose the remote escarpment instead of fencing
			# the circuit with a continuous wall of equally tall dunes.
			var corridor := 0.35 + 0.65 * smoothstep(-0.7,0.7,sin(atan2(p.y,p.x)*3.0+0.8))
			var relief := (ridge * 0.74 + secondary * 0.26) * lerpf(4.0, 24.0, exterior) * corridor
			var height := FLOOR + apron * relief
			# Sink only the outer edge, behind the last ridges: no visible square rim.
			height -= smoothstep(940.0, EXTENT, maxf(absf(p.x), absf(p.y))) * 95.0
			tool.set_uv(p / 12.0)
			tool.add_vertex(Vector3(p.x, height, p.y))
	for z in range(CELLS):
		for x in range(CELLS):
			var a := z * stride + x
			for index in [a, a + 1, a + stride, a + 1, a + stride + 1, a + stride]:
				tool.add_index(index)
	tool.generate_normals()
	var terrain := MeshInstance3D.new()
	terrain.name = "ContinuousDesertDunes"
	terrain.mesh = tool.commit()
	terrain.material_override = material
	# Grazing sunset light otherwise self-shadows the flat apron in repeating
	# cascade bands. It still receives the car, palm and monument shadows.
	terrain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return terrain
