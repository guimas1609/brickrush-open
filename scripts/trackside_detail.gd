extends RefCounted

static func build(root: Node3D,track: RacingTrack) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 81019
	var grass: Array[Transform3D] = []
	var stones: Array[Transform3D] = []
	for i: int in range(track.points.size()):
		var a := track.points[i]
		var b := track.points[(i+1)%track.points.size()]
		var outward := (b-a).normalized().cross(Vector3.UP)
		for side: float in [-1.0,1.0]:
			for count: int in range(18):
				var distance := rng.randf_range(11.85,12.25) if count<6 else rng.randf_range(13.5,17.5)
				var point := a.lerp(b,rng.randf())+outward*side*distance
				var scale := rng.randf_range(0.6,1.5)
				grass.append(Transform3D(Basis(Vector3.UP,rng.randf_range(0,TAU)).scaled(Vector3.ONE*scale),point))
			for count: int in range(4):
				var point := a.lerp(b,rng.randf())+outward*side*rng.randf_range(7.0,11.5)
				point.y = 0.018
				stones.append(Transform3D(Basis.from_euler(Vector3(rng.randf(),rng.randf()*TAU,rng.randf())).scaled(Vector3(rng.randf_range(0.018,0.055),0.025,rng.randf_range(0.025,0.065))),point))
	var blades := SurfaceTool.new()
	blades.begin(Mesh.PRIMITIVE_TRIANGLES)
	for angle: float in [0.0,1.05,2.10]:
		var right := Vector3(cos(angle),0,sin(angle))*0.07
		for point: Vector3 in [-right,Vector3(0.025,0.28,0.02),right]:
			blades.set_normal(Vector3.UP)
			blades.set_color(Color("3e5128") if point.y>0 else Color("25321b"))
			blades.add_vertex(point)
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.roughness = 1
	var tuft := blades.commit()
	for start: int in range(0,grass.size(),216):
		var chunk: Array[Transform3D] = grass.slice(start,mini(start+216,grass.size()))
		var batch := CircuitArt._batch(root,"TracksideGrass",tuft,material,chunk)
		batch.visibility_range_end = 65.0
		batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pebble := SphereMesh.new()
	pebble.radius = 1
	pebble.height = 2
	pebble.radial_segments = 6
	pebble.rings = 2
	for start: int in range(0,stones.size(),96):
		var chunk: Array[Transform3D] = stones.slice(start,mini(start+96,stones.size()))
		var gravel := CircuitArt._batch(root,"LooseStones",pebble,RacingGeometry.material(Color("655c4a")),chunk)
		gravel.visibility_range_end = 45.0
		gravel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pit_details(root)

static func _pit_details(root: Node3D) -> void:
	var metal := RacingGeometry.material(Color("5c6970"))
	metal.metallic = 0.65
	for z: int in range(-40,41,10):
		for end: float in [-4.2,4.2]:
			var frame := RacingGeometry.box(root,Vector3(0.20,3.2,0.14),Vector3(-65.75,1.6,z+end),Color.WHITE)
			frame.material_override = metal
		RacingGeometry.box(root,Vector3(0.24,0.17,8.5),Vector3(-65.75,3.15,z),Color("56636b"))
		RacingGeometry.box(root,Vector3(1.8,0.10,8.7),Vector3(-65.1,3.32,z),Color("3f4d55"))
		var plaque := Label3D.new()
		plaque.text = "%02d" % ((z+40)/10+1)
		plaque.font_size = 64
		plaque.pixel_size = 0.012
		plaque.position = Vector3(-65.63,3.65,z)
		plaque.rotation.y = PI/2
		root.add_child(plaque)
