extends "res://scripts/p161_model.gd"

# Shared .2 body design. The approved tire lathe, recessed aero faces, hubs,
# cockpit, gloves and steering wheel are inherited, not copied or rebuilt.
const RING_POINTS := 24

func mat(color: Color, metal: float = 0.0, roughness: float = 0.48) -> StandardMaterial3D:
	var result := super.mat(color, metal, roughness)
	if color == RED and not result.has_meta("modern_finish"):
		result.clearcoat = 0.55
		result.clearcoat_roughness = 0.12
		result.set_meta("modern_finish", true)
	return result

func loft(parent: Node3D, label_name: String, sections: Array, color: Color, trough: float = 0.0, foil: bool = false) -> MeshInstance3D:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings: Array = []
	for section: Array in sections:
		var ring: Array[Vector3] = []
		var z: float = section[0]
		var width: float = section[1]
		var low: float = section[2]
		var high: float = section[3]
		var center: float = section[4]
		for j: int in range(RING_POINTS):
			var angle := -PI / 2 + TAU * j / RING_POINTS
			var sx := sin(angle)
			var cy := -cos(angle)
			var x := signf(sx) * pow(absf(sx), 0.65)
			var y := (low + high) * 0.5 + signf(cy) * pow(absf(cy), 0.62) * (high - low) * 0.5
			if cy > 0:
				y -= trough * (1.0 - x * x)
			if foil:
				var u := clampf((1.0 - x) * 0.5, 0, 1)
				var thickness := maxf(0.012, 5.0 * (0.2969 * sqrt(u) - 0.126 * u - 0.3516 * u * u + 0.2843 * pow(u, 3) - 0.1036 * pow(u, 4)))
				y = (low + high) * 0.5 + (high - low) * (0.3 * 4.0 * u * (1 - u) + signf(cy) * thickness)
			ring.append(Vector3(center + x * width, y, z))
		rings.append(ring)
	tool.set_smooth_group(0)
	for i: int in range(rings.size() - 1):
		for j: int in range(RING_POINTS):
			var k := (j + 1) % RING_POINTS
			for point: Vector3 in [rings[i][j], rings[i+1][j], rings[i+1][k], rings[i][j], rings[i+1][k], rings[i][k]]:
				tool.add_vertex(point)
	var cap_triangles := 0
	for end: int in [0, rings.size() - 1]:
		tool.set_smooth_group(1 if end == 0 else 2)
		var polygon := PackedVector2Array()
		for point: Vector3 in rings[end]:
			polygon.append(Vector2(point.x, point.y))
		# Cambered foils and sculpted channels can be concave. A center fan
		# would cross the silhouette and leave inverted cap triangles.
		var indices := Geometry2D.triangulate_polygon(polygon)
		cap_triangles = indices.size() / 3
		for j: int in range(0, indices.size(), 3):
			var face: Array = [rings[end][indices[j]], rings[end][indices[j+1]], rings[end][indices[j+2]]]
			if end == rings.size() - 1:
				face.reverse()
			for point: Vector3 in face:
				tool.add_vertex(point)
	tool.generate_normals()
	var node := mesh_node(parent, tool.commit(), mat(color))
	node.name = label_name
	node.set_meta("modern_panel", true)
	node.set_meta("cap_triangles", cap_triangles)
	return node

func _ready() -> void:
	name = identity.prototype_name.replace(".", "_")
	exterior = Node3D.new()
	exterior.name = "FixedBodywork"
	add_child(exterior)
	_floor()
	_front_nose()
	for side: float in [-1.0, 1.0]:
		_sidepod(side)
		loft(exterior, "CockpitCoaming", [[-0.81,0.07,0.32,0.66,side*0.40],[-0.35,0.075,0.32,0.68,side*0.41],[0.48,0.075,0.32,0.67,side*0.41],[0.82,0.095,0.31,0.69,side*0.37]], RED)
		_front_running_gear(side)
		for z: float in [-1.64, 1.65]:
			_wheel(side, z, z > 0)
		for fore: float in [-0.29, 0.27]:
			for y: float in [0.30, 0.49]:
				link(exterior, Vector3(side*0.24,y,1.65+fore), Vector3(side*1.04,0.42,1.65), 0.018, BLACK)
		link(exterior, Vector3(side*0.25,0.75,1.28), Vector3(side*0.92,0.32,1.65), 0.018, BLACK)
		# Compact mirrors with visible supporting spars, not large flat blocks.
		link(exterior, Vector3(side*0.39,0.65,-0.70), Vector3(side*0.65,0.74,-0.58), 0.012, BLACK)
		loft(exterior, "MirrorHousing", [[-0.69,0.095,0.715,0.775,side*0.68],[-0.54,0.10,0.715,0.77,side*0.68]], RED)
		box(exterior, Vector3(side*0.68,0.74,-0.532), Vector3(0.15,0.035,0.006), Color("5b646a"))
	_engine_cover()
	_halo()
	_wing(true)
	_wing(false)
	_cockpit()
	_helmet()
	# Position retained for the shared rain-light module.
	box(exterior, Vector3(0,0.35,2.41), Vector3(0.12,0.10,0.03), RED)

func _floor() -> void:
	loft(exterior, "SculptedFloor", [[-1.12,0.56,0.205,0.25,0],[-0.62,0.99,0.205,0.25,0],[0.4,1.00,0.205,0.25,0],[1.24,0.86,0.205,0.25,0],[1.94,0.62,0.23,0.28,0],[2.36,0.62,0.27,0.31,0]], BLACK)
	for side: float in [-1.0, 1.0]:
		loft(exterior, "FloorEdge", [[-0.75,0.024,0.25,0.34,side*0.97],[0.25,0.022,0.25,0.31,side*0.99],[1.14,0.018,0.25,0.34,side*0.84]], BLACK)
		for i: int in range(7):
			socket(exterior, Vector3(side*0.974,0.26,-0.55+i*0.21), Vector3(side,0,0), GOLD if i%3==0 else BLACK)
		for i: int in range(3):
			loft(exterior, "FloorFence", [[-1.03,0.012,0.22,0.40,side*(0.54+i*0.14)],[-0.63,0.012,0.22,0.35,side*(0.69+i*0.12)]], BLACK)
	for i: int in range(-3, 4):
		loft(exterior, "DiffuserFin", [[1.67,0.009,0.21,0.29,i*0.18],[2.05,0.009,0.23,0.37,i*0.18],[2.36,0.009,0.27,0.46,i*0.18]], BLACK)
	link(exterior, Vector3(0,0.49,1.96), Vector3(0,0.49,2.32), 0.065, BLACK)

func _front_nose() -> void:
	var nose := Node3D.new()
	nose.name = "ModernFrontAssembly"
	exterior.add_child(nose)
	loft(nose, "ContinuousNose", [[-3.01,0.025,0.33,0.35,0],[-2.99,0.07,0.31,0.37,0],[-2.97,0.10,0.30,0.38,0],[-2.87,0.13,0.29,0.40,0],[-2.53,0.145,0.30,0.45,0],[-2.10,0.165,0.33,0.50,0],[-1.65,0.205,0.35,0.55,0],[-1.21,0.28,0.34,0.61,0],[-0.79,0.38,0.30,0.665,0]], RED)
	for side: float in [-1.0,1.0]:
		var points := [Vector3(side*0.052,0.412,-2.77),Vector3(side*0.075,0.493,-2.20),Vector3(side*0.12,0.557,-1.65),Vector3(side*0.22,0.655,-0.87)]
		for i: int in range(points.size()-1):
			link(nose, points[i], points[i+1], 0.0045, GOLD)
		for z: float in [-1.26,-1.08,-0.90]:
			socket(nose, Vector3(side*0.29,0.49,z), Vector3(side,0,0), BLACK)
		link(nose, Vector3(side*0.12,0.34,-2.56), Vector3(side*0.18,0.25,-2.49), 0.019, BLACK)
	label(nose, identity.prototype_name, Vector3(0,0.538,-1.89), Vector3(-PI/2-0.13,0,0), 0.00115)

func _sidepod(side: float) -> void:
	var pod := Node3D.new()
	pod.name = "SculptedSidepodLeft" if side < 0 else "SculptedSidepodRight"
	exterior.add_child(pod)
	var sections: Array = [[-0.48,0.235,0.49,0.76,side*0.70],[-0.22,0.29,0.39,0.76,side*0.70],[0.15,0.295,0.34,0.71,side*0.70],[0.54,0.25,0.31,0.61,side*0.66],[0.90,0.20,0.29,0.49,side*0.55],[1.23,0.145,0.28,0.40,side*0.43],[1.48,0.10,0.28,0.36,side*0.34]]
	loft(pod, "UndercutBody", sections, RED, 0.055)
	# Recessed radiator mouth at the leading face, framed by the body above.
	loft(pod, "RadiatorMouth", [[-0.505,0.19,0.535,0.681,side*0.70],[-0.49,0.19,0.535,0.681,side*0.70]], BLACK)
	loft(pod, "IntakeLip", [[-0.525,0.24,0.695,0.735,side*0.70],[-0.32,0.265,0.705,0.754,side*0.70]], RED)
	var previous := Vector3.ZERO
	for i: int in range(33):
		var z := lerpf(-0.44,1.30,i/32.0)
		var point := pod_surface(sections,z,side*PI*0.70) + Vector3(side*0.008,0.008,0)
		if i > 0:
			link(pod, previous, point, 0.006, GOLD)
		previous = point
	for i: int in range(5):
		var z := 0.02+i*0.145
		var y := 0.73-i*0.038
		var slot := box(pod, Vector3(side*(0.65-i*0.027),y,z), Vector3(0.20,0.009,0.018), BLACK)
		slot.rotation.y = side*0.22
	for z: float in [-0.13,0.43,0.95]:
		socket(pod, Vector3(side*(0.985 if z<0.5 else 0.72),0.43 if z<0.5 else 0.34,z), Vector3(side,0,0), BLACK)
	label(pod, identity.prototype_name, Vector3(side*1.014,0.51,0.08), Vector3(0,side*PI/2,0), 0.0016)

func pod_surface(sections: Array, z: float, angle: float) -> Vector3:
	for i: int in range(sections.size()-1):
		if z <= sections[i+1][0]:
			var t: float = inverse_lerp(sections[i][0],sections[i+1][0],z)
			var width: float = lerpf(sections[i][1],sections[i+1][1],t)
			var low: float = lerpf(sections[i][2],sections[i+1][2],t)
			var high: float = lerpf(sections[i][3],sections[i+1][3],t)
			var center: float = lerpf(sections[i][4],sections[i+1][4],t)
			var x := signf(sin(angle))*pow(absf(sin(angle)),0.65)
			var y := (low+high)*0.5 + pow(-cos(angle),0.62)*(high-low)*0.5 - 0.055*(1-x*x)
			return Vector3(center+x*width,y,z)
	return Vector3.ZERO

func _engine_cover() -> void:
	loft(exterior, "CokeBottleEngineCover", [[0.69,0.29,0.30,1.04,0],[0.88,0.28,0.30,1.12,0],[1.12,0.24,0.29,1.00,0],[1.42,0.19,0.29,0.85,0],[1.73,0.145,0.30,0.70,0],[2.02,0.105,0.32,0.59,0],[2.18,0.075,0.34,0.54,0]], RED)
	loft(exterior, "Airbox", [[0.64,0.145,0.87,1.24,0],[0.83,0.17,0.87,1.25,0],[1.03,0.135,0.81,1.10,0]], RED)
	loft(exterior, "AirboxOpening", [[0.624,0.094,1.00,1.177,0],[0.64,0.094,1.00,1.177,0]], BLACK)
	loft(exterior, "SharkFin", [[1.00,0.010,0.86,1.13,0],[1.43,0.010,0.72,0.98,0],[1.89,0.010,0.54,0.73,0]], RED)
	var ridge := [Vector3(0,1.26,0.80),Vector3(0,1.14,1.03),Vector3(0,0.99,1.42),Vector3(0,0.74,1.90)]
	for i: int in range(ridge.size()-1):
		link(exterior, ridge[i], ridge[i+1], 0.006, GOLD)
	for side: float in [-1.0,1.0]:
		for z: float in [0.94,1.33,1.72]:
			socket(exterior, Vector3(side*0.17,0.66,z), Vector3(side,0,0), BLACK)

func _halo() -> void:
	var previous := Vector3.ZERO
	for i: int in range(49):
		var angle := -PI/2 + PI*i/48.0
		var point := Vector3(0.42*sin(angle),1.02+0.018*cos(angle),0.58-1.36*cos(angle))
		if i > 0:
			link(exterior, previous, point, 0.027, BLACK)
		previous = point
	for side: float in [-1.0,1.0]:
		link(exterior, Vector3(side*0.42,0.64,0.58), Vector3(side*0.42,1.02,0.58), 0.031, BLACK)
	link(exterior, Vector3(0,0.63,-0.78), Vector3(0,1.038,-0.78), 0.017, BLACK)

func _wing(front: bool) -> void:
	var wing := Node3D.new()
	wing.name = "FrontWing" if front else "RearWing"
	add_child(wing)
	var span := 1.27 if front else 0.98
	var origin_z := -2.65 if front else 2.31
	var height := 0.23 if front else 0.97
	var count := 4 if front else 2
	for flap: int in range(count):
		var blade := Node3D.new()
		blade.rotation.y = PI/2
		blade.position = Vector3(0,height+flap*(0.049 if front else 0.17),origin_z+flap*(0.12 if front else 0.13))
		wing.add_child(blade)
		var sections: Array = []
		for i: int in range(33):
			var x := lerpf(-span,span,i/32.0)
			var edge := absf(x)/span
			var sweep := 0.24*pow(edge,1.7) if front else -0.05*pow(edge,2)
			var rise := 0.025*edge*edge if front else 0.12*pow(edge,3)
			var chord := lerpf(0.29,0.19,edge) if front else lerpf(0.50,0.40,edge)
			sections.append([x,chord*0.5,rise,rise+(0.038 if front else 0.065),-sweep])
		loft(blade, "FrontFlap%d" % flap if front else "RearFlap%d" % flap, sections, RED if flap >= (2 if front else 1) else BLACK, 0, true)
	for side: float in [-1.0,1.0]:
		loft(wing, "Endplate", [[origin_z-0.22,0.025,height-0.055,height+0.23,side*span],[origin_z+0.12,0.025,height-0.035,height+0.27,side*span],[origin_z+0.53,0.025,height+0.04,height+0.30,side*span]], RED)
		link(wing, Vector3(side*span,height+0.23,origin_z-0.17), Vector3(side*span,height+0.29,origin_z+0.48), 0.008, GOLD)
		for i: int in range(3):
			socket(wing, Vector3(side*(span+0.028),height+0.09,origin_z-0.08+i*0.19), Vector3(side,0,0), BLACK)
		if front:
			for x: float in [0.33,0.78,1.08]:
				panel(wing, [[origin_z-0.06,0.009,height-0.01,height+0.08,side*x],[origin_z+0.37,0.009,height+0.05,height+0.23,side*x]], BLACK)
		else:
			link(wing, Vector3(side*0.20,0.37,1.99), Vector3(side*0.22,1.04,2.28), 0.024, BLACK)
	if not front:
		label(wing, identity.prototype_name, Vector3(0,1.17,2.725), Vector3.ZERO, 0.0017)
		link(wing, Vector3(-0.23,1.22,2.38), Vector3(0.23,1.22,2.38), 0.014, BLACK)

func _helmet() -> void:
	var helmet := Node3D.new()
	helmet.name = "ExternalHelmet"
	helmet.position = Vector3(0,0.83,0.24)
	add_child(helmet)
	ellipsoid(helmet, Vector3.ZERO, Vector3(0.29,0.32,0.31), Color("d6d8dd"), 0.25)
	ellipsoid(helmet, Vector3(0,-0.18,0.01), Vector3(0.20,0.17,0.19), Color("24262c"), 0.9)
	ellipsoid(helmet, Vector3(0,-0.25,0.02), Vector3(0.44,0.19,0.29), Color("24262c"), 0.9)
	var visor := SurfaceTool.new()
	visor.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in range(24):
		for index: Vector2i in [Vector2i(i,0),Vector2i(i+1,0),Vector2i(i+1,1),Vector2i(i,0),Vector2i(i+1,1),Vector2i(i,1)]:
			var theta := lerpf(-1.32,1.32,index.x/24.0)
			var y := lerpf(-0.012,0.055,float(index.y))
			var radial := sqrt(1.0-pow(y/0.16,2))
			visor.add_vertex(Vector3(sin(theta)*0.149*radial,y,-cos(theta)*0.161*radial))
	visor.generate_normals()
	mesh_node(helmet,visor.commit(),mat(Color("101b25"),0.1,0.13))
	link(helmet, Vector3(0,0.164,-0.015), Vector3(0,0.14,0.10), 0.015, GOLD)
