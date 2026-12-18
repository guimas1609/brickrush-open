extends RefCounted

static func build(root: Node3D, track: RacingTrack) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 20737
	var positions: Array[Transform3D] = []
	for i: int in range(0,track.points.size(),3):
		var tangent := (track.points[(i+1)%track.points.size()]-track.points[i]).normalized()
		for side: float in [-1.0,1.0]:
			var at := track.points[i]+tangent.cross(Vector3.UP)*side*random.randf_range(19,25)
			if at.x < -58 and absf(at.z) < 70:
				continue
			var scale := random.randf_range(2.0,3.0)
			positions.append(Transform3D(Basis(Vector3.UP,random.randf_range(0,TAU)).scaled(Vector3.ONE*scale),at))
			if positions.size() >= 6:
				_tree_cluster(root,positions)
				positions = []
	if not positions.is_empty():
		_tree_cluster(root,positions)
	_grandstands(root)
	preload("res://scripts/trackside_detail.gd").build(root,track)

static func _tree_cluster(root: Node3D, positions: Array[Transform3D]) -> void:
	var cluster := CircuitArt._batch(root,"DetailedTrees",preload("res://assets/models/tree_forest.res"),null,positions)
	cluster.set_script(preload("res://scripts/tree_cluster.gd"))
	# The node has already entered the tree before its script is attached.
	cluster.set_process(true)
	cluster.set("car",root.get("car"))
	var center := Vector3.ZERO
	for pose: Transform3D in positions:
		center += pose.origin
	cluster.set("center",center/float(positions.size()))

static func _grandstands(root: Node3D) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 1007
	var people: Array[Transform3D] = []
	var heads: Array[Transform3D] = []
	for section: int in range(3):
		var z := -42.0-float(section)*15.0
		for row: int in range(5):
			RacingGeometry.box(root,Vector3(1.1,0.25,14),Vector3(-59.5-row*0.9,0.5+row*0.48,z),Color("525b60"))
			for seat: int in range(17):
				if random.randf() < 0.12:
					continue
				var at := Vector3(-59.5-row*0.9,1.0+row*0.48,z-6.3+seat*0.76)
				people.append(Transform3D(Basis.IDENTITY.scaled(Vector3(0.9,random.randf_range(0.85,1.1),1)),at))
				heads.append(Transform3D(Basis.IDENTITY,at+Vector3.UP*0.45))
		# A steel grandstand canopy replaces the repeated low-detail tents.
		RacingGeometry.box(root,Vector3(8.5,0.16,14.6),Vector3(-62.5,4.6,z),Color("39454b"))
		for end: float in [-6.4,6.4]:
			for x: float in [-58.5,-66.0]:
				RacingGeometry.box(root,Vector3(0.10,4.6,0.10),Vector3(x,2.3,z+end),Color("657176"))
			RacingGeometry.box(root,Vector3(8.0,0.13,0.12),Vector3(-62.2,4.3,z+end),Color("869095"))
	var body := CapsuleMesh.new()
	body.radius = 0.18
	body.height = 0.65
	body.radial_segments = 8
	body.rings = 2
	for group: int in range(3):
		var subset: Array[Transform3D] = []
		for i: int in range(group,people.size(),3):
			subset.append(people[i])
		var colors: Array[Color] = [Color("373f4a"),Color("79382f"),Color("817b66")]
		CircuitArt._batch(root,"Spectators",body,RacingGeometry.material(colors[group]),subset)
	var head := SphereMesh.new()
	head.radius = 0.125
	head.height = 0.25
	head.radial_segments = 8
	head.rings = 4
	CircuitArt._batch(root,"SpectatorHeads",head,RacingGeometry.material(Color("aa8e78")),heads)

static func _tent(root: Node3D, at: Vector3) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var corners: Array[Vector3] = [Vector3(-3,0,-4),Vector3(3,0,-4),Vector3(3,0,4),Vector3(-3,0,4)]
	for i: int in range(4):
		tool.add_vertex(corners[i])
		tool.add_vertex(Vector3(0,2.0,0))
		tool.add_vertex(corners[(i+1)%4])
	tool.generate_normals()
	var roof := MeshInstance3D.new()
	roof.mesh = tool.commit()
	roof.position = at
	var material := RacingGeometry.material(Color("a9b1b4"))
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	roof.material_override = material
	root.add_child(roof)
	for corner: Vector3 in corners:
		RacingGeometry.box(root,Vector3(0.06,3,0.06),at+corner-Vector3.UP*1.5,Color("777f85"))
