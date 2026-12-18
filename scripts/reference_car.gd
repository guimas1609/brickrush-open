extends RefCounted

static func build(car: RacingCar) -> void:
	var red := Color("b90812")
	var black := Color("10151b")
	car.add_child(preload("res://scripts/car_halo.gd").new())
	for child: Node in car.get_children():
		if child is MeshInstance3D:
			child.hide()
	for part: VehiclePart in car.parts:
		for child: Node in part.get_children():
			if child is MeshInstance3D:
				child.hide()
		var assembly := BrickAssembly.new()
		assembly.name = "BrickGeometry"
		part.add_child(assembly)
		var white := Color("e9e8df")
		if part.part_id == "chassis":
			assembly.brick(Vector3(0,-0.26,0.05),Vector3(1.72,0.07,2.72),black,false)
			for side: float in [-1.0,1.0]:
				_panel(assembly,Vector3(side*0.47,0,0),-0.40,0.89,0.22,0.30,-0.20,0.08,0.16,white)
				assembly.brick(Vector3(side*0.43,0.12,0.36),Vector3(0.12,0.045,1.12),red,false)
				assembly.brick(Vector3(side*0.37,0.10,0.75),Vector3(0.24,0.26,0.27),red,false)
			_panel(assembly,Vector3.ZERO,-0.82,-0.38,0.48,0.82,-0.20,0.04,0.13,red)
			_panel(assembly,Vector3.ZERO,0.64,1.40,0.75,0.42,-0.20,0.21,0.12,white)
		elif part.part_id == "nose":
			_panel(assembly,Vector3.ZERO,-0.73,0.58,0.19,0.47,-0.14,-0.04,0.12,red)
			_panel(assembly,Vector3(0,0.008,0),-0.73,-0.25,0.195,0.285,-0.04,-0.03,0.024,white)
			assembly.brick(Vector3(0,0.128,0.57),Vector3(0.16,0.022,0.16),red,true)
			_decal(assembly,"12",Vector3(0,0.034,-0.32),Vector3(-PI/2,0,0),black,0.0025)
		elif part.detachable:
			_build_wing(assembly,part.part_id=="front_wing",part.dimensions.x,red,black)
		elif part.part_id.ends_with("sidepod"):
			var side := -1.0 if part.part_id.begins_with("left") else 1.0
			_panel(assembly,Vector3(-side*0.06,0,0),-0.76,-0.16,0.43,0.50,-0.20,0.18,0.22,white)
			_panel(assembly,Vector3(-side*0.10,0,0),-0.15,0.80,0.50,0.23,-0.20,0.22,0.04,white)
			assembly.brick(Vector3(-side*0.06,0.035,-0.775),Vector3(0.32,0.17,0.024),black,false)
			assembly.brick(Vector3(-side*0.06,0.16,-0.76),Vector3(0.44,0.055,0.12),red,false)
			assembly.brick(Vector3(side*0.15,-0.18,-0.05),Vector3(0.05,0.045,1.42),black,false)
			for vent: int in range(4):
				assembly.brick(Vector3(-side*0.04,0.214,-0.12+vent*0.10),Vector3(0.18,0.012,0.035),black,false)
			assembly.brick(Vector3(-side*0.10,0.08,0.65),Vector3(0.24,0.035,0.16),red,true)
			_decal(assembly,"RACING  /  12",Vector3(side*0.178,0.015,-0.38),Vector3(0,side*PI/2,0),black,0.0017)
		elif part.part_id == "engine_cover":
			_panel(assembly,Vector3.ZERO,-0.56,0.63,0.64,0.20,-0.22,0.16,-0.08,red)
			_panel(assembly,Vector3.ZERO,-0.46,0.36,0.24,0.07,-0.08,0.36,0.08,white)
			assembly.brick(Vector3(0,0.28,-0.34),Vector3(0.21,0.17,0.23),red,false)
			assembly.brick(Vector3(0,0.28,-0.465),Vector3(0.14,0.10,0.012),black,false)
			assembly.brick(Vector3(0,0.37,-0.32),Vector3(0.16,0.022,0.16),red,true)
		# Recessed connector rows and segmented fairings suggest Technic without
		# turning the body into hundreds of independent physics objects.
		if part.part_id.ends_with("sidepod"):
			var side := -1.0 if part.part_id.begins_with("left") else 1.0
			_technic_beam(assembly, Vector3(side * 0.18, -0.13, 0.08), side, black)
			for seam: int in range(3):
				assembly.brick(Vector3(-side * 0.04, 0.226, -0.04 + seam * 0.20), Vector3(0.30 - seam * 0.035, 0.005, 0.008), black, false)
		assembly.finish()
		if part.part_id in ["chassis","engine_cover"]:
			_set_exterior_layer(part)
	# Slick tires retain a continuous silhouette; the assembly language belongs
	# to the body and hubs rather than chunky blocks on the contact patch.
	for wheel_index: int in range(car.wheel_rotors.size()):
		var rotor: Node3D = car.wheel_rotors[wheel_index]
		var rear_wheel := wheel_index >= 2
		for child: Node in rotor.get_children():
			if child is MeshInstance3D:
				child.hide()
		var tire := MeshInstance3D.new()
		tire.name = "SlickTire"
		var tire_mesh := CylinderMesh.new()
		tire_mesh.top_radius = car.config.wheel_radius
		tire_mesh.bottom_radius = car.config.wheel_radius
		tire_mesh.height = 0.43 if rear_wheel else 0.34
		tire_mesh.radial_segments = 64
		tire.mesh = tire_mesh
		tire.rotation.z = PI / 2.0
		var rubber := StandardMaterial3D.new()
		rubber.albedo_color = Color("111419")
		rubber.roughness = 0.88
		rubber.metallic_specular = 0.25
		tire.material_override = rubber
		rotor.add_child(tire)
		_build_rims(rotor,0.216 if rear_wheel else 0.169)
	# Wishbones remain visual: tire forces and suspension calibration are unchanged.
	var suspension := BrickAssembly.new()
	car.add_child(suspension)
	for at: Vector3 in car.wheel_positions:
		for fore: float in [-0.25,0.25]:
			for height: float in [-0.10,0.06]:
				var inner := Vector3(signf(at.x)*0.29,height,at.z+fore)
				var outer := Vector3(at.x,-0.16,at.z)
				var delta := outer-inner
				suspension.brick((inner+outer)*0.5,Vector3(0.028,delta.length(),0.035),black,false,Basis(Quaternion(Vector3.UP,delta.normalized())))
	suspension.finish()
	_build_rear(car, red, black)

static func _technic_beam(assembly: BrickAssembly, at: Vector3, side: float, color: Color) -> void:
	assembly.brick(at, Vector3(0.045, 0.075, 0.64), color, false)
	var socket := TorusMesh.new()
	socket.inner_radius = 0.012
	socket.outer_radius = 0.022
	socket.rings = 12
	socket.ring_segments = 6
	var pose := Basis(Vector3.FORWARD, PI / 2.0)
	for hole: int in range(7):
		var center := at + Vector3(side * 0.024, 0, (hole - 3) * 0.085)
		assembly._add("technic_sockets", socket, BrickAssembly.plastic(Color("333840")), Transform3D(pose, center))

static func _build_rear(car: RacingCar, red: Color, black: Color) -> void:
	var rear := BrickAssembly.new()
	rear.name = "RearStructure"
	car.add_child(rear)
	# Gearbox casing, crash structure and diffuser connect the rear silhouette.
	rear.brick(Vector3(0,-0.13,1.52),Vector3(0.45,0.31,0.82),black)
	rear.brick(Vector3(0,-0.25,1.90),Vector3(1.40,0.07,0.65),black,false)
	for fin: int in range(-3,4):
		rear.brick(Vector3(fin*0.19,-0.18,2.02),Vector3(0.035,0.19,0.44),black,false,Basis(Vector3.RIGHT,-0.14))
	for side: float in [-1.0,1.0]:
		rear.brick(Vector3(side*0.30,0.23,1.78),Vector3(0.065,0.79,0.14),black,false)
		rear.brick(Vector3(side*0.46,-0.05,1.63),Vector3(0.12,0.24,0.45),red)
	rear.brick(Vector3(0,-0.08,2.16),Vector3(0.19,0.24,0.08),black,false)
	rear.finish()
	var light := StandardMaterial3D.new()
	light.albedo_color = Color("ff2414")
	light.emission_enabled = true
	light.emission = Color("ff1605")
	light.emission_energy_multiplier = 4.0
	for x: int in range(3):
		for y: int in range(3):
			var led := MeshInstance3D.new()
			var sphere := SphereMesh.new()
			sphere.radius = 0.018
			sphere.height = 0.036
			led.mesh = sphere
			led.material_override = light
			led.position = Vector3((x-1)*0.049,-0.08+(y-1)*0.055,2.21)
			car.add_child(led)
	var exhaust := MeshInstance3D.new()
	var pipe := CylinderMesh.new()
	pipe.top_radius = 0.085
	pipe.bottom_radius = 0.085
	pipe.height = 0.22
	pipe.radial_segments = 24
	exhaust.mesh = pipe
	exhaust.material_override = BrickAssembly.plastic(Color("34333a"))
	exhaust.rotation.x = PI*0.5
	exhaust.position = Vector3(0,0.21,1.98)
	car.add_child(exhaust)
	var opening := MeshInstance3D.new()
	var disk := CylinderMesh.new()
	disk.top_radius = 0.066
	disk.bottom_radius = 0.066
	disk.height = 0.005
	opening.mesh = disk
	opening.material_override = BrickAssembly.plastic(Color("050607"))
	opening.rotation.x = PI*0.5
	opening.position = Vector3(0,0.21,2.095)
	car.add_child(opening)

static func _build_wing(assembly: BrickAssembly, front: bool, width: float, red: Color, black: Color) -> void:
	var white := Color("e9e8df")
	for element: int in range(3):
		assembly.brick(Vector3(0,element*0.047,(element-1)*0.145),Vector3(width-0.08,0.038,0.13),white if front else red,false,Basis(Vector3.RIGHT,-0.10))
	for side: float in [-1.0,1.0]:
		assembly.brick(Vector3(side*(width*0.5-0.025),0.045,0),Vector3(0.045,0.22,0.49),white if front else red,false)
		assembly.brick(Vector3(side*0.28,-0.13,0.04),Vector3(0.045,0.27,0.10),black,false)
		assembly.brick(Vector3(side*(width*0.5-0.12),0.14,0.13),Vector3(0.16,0.020,0.16),red,true)
	if not front:
		assembly.brick(Vector3(0,0.05,0.22),Vector3(width-0.10,0.20,0.055),red,false)
		assembly.brick(Vector3(0,-0.025,0.252),Vector3(width-0.12,0.027,0.008),white,false)
		_decal(assembly,"BRICK RUSH",Vector3(0,0.06,0.255),Vector3.ZERO,white,0.0023)

static func _decal(parent: Node3D,text: String,at: Vector3,angles: Vector3,color: Color,pixel: float) -> void:
	var label := Label3D.new()
	label.text = text
	label.font_size = 44
	label.pixel_size = pixel
	label.modulate = color
	label.outline_size = 0
	label.position = at
	label.rotation = angles
	label.double_sided = false
	parent.add_child(label)

static func _panel(parent: Node3D,origin: Vector3,front: float,back: float,wf: float,wb: float,bottom: float,tf: float,tb: float,color: Color) -> void:
	# Tapered moulded LEGO panel: large faces replace stacks of tiny bricks.
	var points: Array[Vector3] = [Vector3(-wf/2,bottom,front),Vector3(wf/2,bottom,front),Vector3(wb/2,bottom,back),Vector3(-wb/2,bottom,back),Vector3(-wf/2,tf,front),Vector3(wf/2,tf,front),Vector3(wb/2,tb,back),Vector3(-wb/2,tb,back)]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for face: Array in [[0,1,5,4],[3,7,6,2],[0,4,7,3],[1,2,6,5],[4,5,6,7],[0,3,2,1]]:
		var normal := (points[face[2]]-points[face[0]]).cross(points[face[1]]-points[face[0]]).normalized()
		for index: int in [0,1,2,0,2,3]:
			var point := points[face[index]]
			tool.set_normal(normal)
			tool.set_uv(Vector2(point.x,point.z))
			tool.add_vertex(point)
	tool.generate_tangents()
	var mesh := MeshInstance3D.new()
	mesh.mesh = tool.commit()
	mesh.position = origin
	mesh.material_override = BrickAssembly.plastic(color)
	parent.add_child(mesh)

static func _build_rims(rotor: Node3D, offset: float) -> void:
	var rim := BrickAssembly.new()
	rotor.add_child(rim)
	for side: float in [-1.0,1.0]:
		for segment: int in range(32):
			var angle := TAU*segment/32.0
			var pose := Basis(Vector3.RIGHT,angle)
			rim.brick(Vector3(side*offset,cos(angle)*0.23,sin(angle)*0.23),Vector3(0.018,0.025,0.049),Color("ddd5bf"),false,pose)
		for spoke: int in range(10):
			var angle := TAU*spoke/10.0
			rim.brick(Vector3(side*(offset+0.005),cos(angle)*0.12,sin(angle)*0.12),Vector3(0.025,0.18,0.025),Color("414752"),false,Basis(Vector3.RIGHT,angle))
		rim.brick(Vector3(side*(offset+0.011),0,0),Vector3(0.035,0.085,0.085),Color("caa64d"),false)
	rim.finish()

static func _set_exterior_layer(node: Node) -> void:
	if node is VisualInstance3D:
		node.layers = 1 << 8
	for child: Node in node.get_children():
		_set_exterior_layer(child)
