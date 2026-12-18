extends Node3D

# Design-only model, independent of RacingCar, its collision and its tuning.
const RED := Color("a80d20")
const GOLD := Color("bd9144")
const BLACK := Color("171a20")
var materials: Dictionary = {}
var wheel: Node3D
var hands: Node3D
var exterior: Node3D
@export var identity: Resource = preload("res://resources/p161_identity.tres")

func mat(color: Color, metal: float = 0.0, roughness: float = 0.48) -> StandardMaterial3D:
	var base := color
	if color == RED:
		color = identity.primary
		metal = 0.0
		roughness = identity.paint_roughness
	elif color == GOLD:
		color = identity.accent
		metal = identity.accent_metallic
		roughness = identity.accent_roughness
	var key := str(color, metal, roughness)
	if not materials.has(key):
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.metallic = metal
		material.roughness = roughness
		if base == RED or base == GOLD:
			material.clearcoat_enabled = true
			material.clearcoat = 0.18
			material.clearcoat_roughness = 0.24
		materials[key] = material
	return materials[key]

func mesh_node(parent: Node3D, mesh: Mesh, material: Material, at: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position = at
	parent.add_child(node)
	return node

func box(parent: Node3D, at: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return mesh_node(parent, mesh, mat(color, 0.55 if color == GOLD else 0.0), at)

func link(parent: Node3D, a: Vector3, b: Vector3, radius: float, color: Color) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = a.distance_to(b)
	mesh.radial_segments = 16
	var node := mesh_node(parent, mesh, mat(color, 0.55 if color == GOLD else 0.0), (a+b)*0.5)
	node.quaternion = Quaternion(Vector3.UP, (b-a).normalized())
	return node

func ellipsoid(parent: Node3D, at: Vector3, size: Vector3, color: Color, roughness: float = 0.8) -> void:
	var sphere := SphereMesh.new()
	sphere.radius = 0.5
	sphere.height = 1.0
	sphere.radial_segments = 24
	sphere.rings = 12
	var node := mesh_node(parent, sphere, mat(color, 0.0, roughness), at)
	node.scale = size

# Cross sections: z, half-width, lower y, upper y, center x. Eight-sided
# bevel sections produce molded fairings rather than stacked rectangular boxes.
func panel(parent: Node3D, sections: Array, color: Color) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings: Array = []
	for section: Array in sections:
		var z: float = section[0]
		var w: float = section[1]
		var low: float = section[2]
		var high: float = section[3]
		var x: float = section[4]
		var bevel := minf((high-low)*0.22, w*0.2)
		rings.append([Vector3(x-w+bevel,low,z),Vector3(x+w-bevel,low,z),Vector3(x+w,low+bevel,z),Vector3(x+w,high-bevel,z),Vector3(x+w-bevel,high,z),Vector3(x-w+bevel,high,z),Vector3(x-w,high-bevel,z),Vector3(x-w,low+bevel,z)])
	for i: int in range(rings.size()-1):
		for j: int in range(8):
			tool.set_smooth_group(j)
			var k := (j+1)%8
			for point: Vector3 in [rings[i][j],rings[i+1][j],rings[i+1][k],rings[i][j],rings[i+1][k],rings[i][k]]:
				tool.add_vertex(point)
	for end: int in [0, rings.size()-1]:
		tool.set_smooth_group(8 if end==0 else 9)
		for j: int in range(1,7):
			var face: Array = [rings[end][0],rings[end][j],rings[end][j+1]]
			if end == rings.size()-1:
				face.reverse()
			for point: Vector3 in face:
				tool.add_vertex(point)
	tool.generate_normals()
	var instance := mesh_node(parent, tool.commit(), mat(color, 0.55 if color == GOLD else 0.0))
	instance.set_meta("molded_panel",true)

func socket(parent: Node3D, at: Vector3, axis: Vector3, color: Color = GOLD) -> void:
	var torus := TorusMesh.new()
	torus.inner_radius = 0.017
	torus.outer_radius = 0.029
	torus.rings = 16
	torus.ring_segments = 8
	var node := mesh_node(parent, torus, mat(color, 0.5), at)
	node.quaternion = Quaternion(Vector3.UP, axis)
	# Dark recessed center gives a readable socket without a separate collider.
	var disk := CylinderMesh.new()
	disk.top_radius = 0.017
	disk.bottom_radius = 0.017
	disk.height = 0.003
	disk.radial_segments = 16
	var inset := mesh_node(parent, disk, mat(Color("08090c")), at-axis*0.003)
	inset.quaternion = node.quaternion

func label(parent: Node3D, text: String, at: Vector3, rotation_value: Vector3, pixel: float) -> void:
	var node := Label3D.new()
	node.text = identity.prototype_name if text == "P16.1" else text
	node.font_size = 64
	node.pixel_size = pixel
	node.modulate = Color("ead5a9")
	node.outline_size = 0
	node.double_sided = false
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.position = at
	node.rotation = rotation_value
	parent.add_child(node)

func _ready() -> void:
	name = identity.prototype_name.replace(".","_")
	exterior = Node3D.new()
	exterior.name = "FixedBodywork"
	add_child(exterior)
	box(exterior,Vector3(0,0.21,0.61),Vector3(1.85,0.06,2.78),BLACK)
	_front_nose()
	for side: float in [-1.0,1.0]:
		# Open cockpit bounded by narrow coaming, not a solid center chassis.
		panel(exterior,[[-0.79,0.09,0.29,0.63,side*0.39],[-0.30,0.085,0.30,0.67,side*0.41],[0.65,0.09,0.30,0.66,side*0.41],[0.88,0.10,0.30,0.60,side*0.38]],RED)
		for i: int in range(5):
			var z := -0.25+i*0.30
			var width := lerpf(0.30,0.19,float(i)/4)
			panel(exterior,[[z,width,0.29,0.65-i*0.026,side*0.68],[z+0.287,width-0.012,0.29,0.63-i*0.026,side*0.68]],RED)
			link(exterior,Vector3(side*0.94,0.36,z+0.02),Vector3(side*0.94,0.36,z+0.26),0.014,GOLD)
			for offset: float in [0.05,0.20]:
				socket(exterior,Vector3(side*0.94,0.46,z+offset),Vector3(side,0,0),BLACK)
		box(exterior,Vector3(side*0.68,0.52,-0.27),Vector3(0.42,0.18,0.025),BLACK)
		link(exterior,Vector3(side*0.94,0.49,-0.29),Vector3(side*0.94,0.63,-0.29),0.022,RED)
		label(exterior,"P16.1",Vector3(side*1.005,0.53,0.15),Vector3(0,side*PI/2,0),0.002)
		for i: int in range(5):
			box(exterior,Vector3(side*0.69,0.645-i*0.026,-0.14+i*0.30),Vector3(0.36,0.008,0.018),BLACK)
		for z: float in [-1.64,1.65]:
			if z>0:
				for fore: float in [-0.31,0.31]:
					for height: float in [0.30,0.47]:
						link(exterior,Vector3(side*0.31,height,z+fore),Vector3(side*1.04,0.40,z),0.018,BLACK)
			_wheel(side,z,z>0)
		_front_running_gear(side)
		# Structural beams expose selected connector rows along the floor edge.
		box(exterior,Vector3(side*0.90,0.255,0.31),Vector3(0.07,0.07,2.10),BLACK)
		for i: int in range(17):
			socket(exterior,Vector3(side*0.942,0.26,-0.65+i*0.12),Vector3(side,0,0),GOLD if i%5==0 else BLACK)
		link(exterior,Vector3(side*0.42,0.64,0.58),Vector3(side*0.42,1.02,0.58),0.032,BLACK)
	# Engine cover sweeps down to the gearbox, with a raised intake behind head.
	for i: int in range(5):
		var z := 0.78+i*0.25
		panel(exterior,[[z,0.31-i*0.044,0.31,1.01-i*0.10,0.0],[z+0.239,0.31-(i+1)*0.044,0.31,1.01-(i+1)*0.10,0.0]],RED)
		box(exterior,Vector3(0,1.018-i*0.10,z+0.10),Vector3(0.035,0.014,0.20),GOLD)
	panel(exterior,[[0.65,0.12,0.79,1.12,0.0],[0.90,0.13,0.78,1.13,0.0],[1.09,0.10,0.74,1.02,0.0]],RED)
	box(exterior,Vector3(0,0.978,0.643),Vector3(0.17,0.17,0.008),BLACK)
	var previous := Vector3.ZERO
	for i: int in range(33):
		var angle := -PI/2+PI*i/32.0
		var point := Vector3(0.42*sin(angle),1.02,0.58-1.36*cos(angle))
		if i>0:
			link(exterior,previous,point,0.031,BLACK)
		previous = point
	link(exterior,Vector3(0,0.62,-0.78),Vector3(0,1.02,-0.78),0.018,BLACK)
	_wing(true)
	_wing(false)
	box(exterior,Vector3(0,0.26,2.02),Vector3(1.42,0.045,0.75),BLACK)
	for i: int in range(-3,4):
		box(exterior,Vector3(i*0.20,0.32,2.12),Vector3(0.018,0.15,0.48),BLACK)
	link(exterior,Vector3(0,0.48,1.95),Vector3(0,0.48,2.25),0.07,BLACK)
	box(exterior,Vector3(0,0.35,2.41),Vector3(0.12,0.10,0.03),RED)
	_cockpit()

func _front_nose() -> void:
	var nose := Node3D.new()
	nose.name = "RefinedFrontAssembly"
	exterior.add_child(nose)
	# Three long molded fairings replace the staircase of seven short blocks.
	panel(nose,[[-2.86,0.095,0.315,0.385,0.0],[-2.73,0.125,0.30,0.425,0.0],[-2.37,0.155,0.32,0.465,0.0],[-2.15,0.175,0.34,0.495,0.0]],RED)
	panel(nose,[[-2.138,0.177,0.34,0.498,0.0],[-1.82,0.225,0.355,0.545,0.0],[-1.45,0.28,0.365,0.585,0.0]],RED)
	panel(nose,[[-1.438,0.282,0.365,0.588,0.0],[-1.12,0.34,0.355,0.64,0.0],[-0.79,0.38,0.31,0.665,0.0]],RED)
	label(nose,"P16.1",Vector3(0,0.554,-1.88),Vector3(-PI/2-0.14,0,0),0.00135)
	for side: float in [-1.0,1.0]:
		var rail := [Vector3(side*0.061,0.432,-2.68),Vector3(side*0.095,0.500,-2.16),Vector3(side*0.15,0.593,-1.44),Vector3(side*0.23,0.672,-0.82)]
		for i: int in range(rail.size()-1):
			link(nose,rail[i],rail[i+1],0.006,GOLD)
		# Longitudinal mounting beams, black inset sockets and exposed end pins.
		for i: int in range(7):
			var z := -1.47+i*0.095
			var x := side*lerpf(0.29,0.37,i/6.0)
			socket(nose,Vector3(x,0.48,z),Vector3(side,0,0),BLACK)
		link(nose,Vector3(side*0.19,0.36,-2.44),Vector3(side*0.19,0.25,-2.34),0.022,BLACK)
		link(nose,Vector3(side*0.31,0.34,-1.35),Vector3(side*0.45,0.26,-0.84),0.023,BLACK)
		panel(nose,[[-1.40,0.018,0.20,0.29,side*0.37],[-1.08,0.02,0.20,0.34,side*0.45],[-0.79,0.025,0.20,0.34,side*0.53]],BLACK)
		# Small outward mirrors add silhouette around the cockpit entrance.
		link(nose,Vector3(side*0.38,0.63,-0.73),Vector3(side*0.61,0.73,-0.63),0.014,BLACK)
		panel(nose,[[-0.72,0.105,0.70,0.77,side*0.64],[-0.56,0.105,0.70,0.77,side*0.64]],RED)

func _front_running_gear(side: float) -> void:
	var assembly := Node3D.new()
	assembly.name = "FrontHubAndSuspension"
	exterior.add_child(assembly)
	# Upright and brake duct make the wishbones connect to a tangible hub.
	link(assembly,Vector3(side*0.89,0.27,-1.64),Vector3(side*0.89,0.57,-1.64),0.043,BLACK)
	link(assembly,Vector3(side*0.87,0.43,-1.64),Vector3(side*1.04,0.43,-1.64),0.073,BLACK)
	panel(assembly,[[-1.84,0.065,0.33,0.49,side*0.84],[-1.64,0.075,0.31,0.54,side*0.84],[-1.50,0.05,0.32,0.47,side*0.84]],BLACK)
	for level: float in [0.31,0.52]:
		for z: float in [-1.96,-1.18]:
			var inner := Vector3(side*0.29,level,z)
			var outer := Vector3(side*0.89,level-0.02,-1.64)
			link(assembly,inner,outer,0.022,BLACK)
			socket(assembly,inner+Vector3(side*0.018,0,0),Vector3(side,0,0),GOLD)
	link(assembly,Vector3(side*0.31,0.64,-1.15),Vector3(side*0.89,0.31,-1.64),0.018,BLACK)
	link(assembly,Vector3(side*0.32,0.43,-1.30),Vector3(side*0.88,0.43,-1.58),0.012,GOLD)
	for side_z: float in [-1.95,-1.20]:
		link(assembly,Vector3(side*0.30,0.32,side_z),Vector3(side*0.30,0.52,side_z),0.025,RED)

func _wing(front: bool) -> void:
	var assembly := Node3D.new()
	assembly.name = "FrontWing" if front else "RearWing"
	add_child(assembly)
	var half_width := 1.30 if front else 0.98
	var z := -2.61 if front else 2.26
	var height := 0.23 if front else 1.00
	for element: int in range(4):
		var blade := Node3D.new()
		blade.position = Vector3(0,height+element*0.047,z+element*0.145)
		blade.rotation.y = PI/2
		assembly.add_child(blade)
		var sections: Array = []
		for segment: int in range(33):
			var x := lerpf(-half_width,half_width,segment/32.0)
			var sweep := 0.18*pow(absf(x)/half_width,1.7)
			var camber := 0.035*pow(x/half_width,2)
			sections.append([x,0.061,camber,camber+0.027,-sweep])
		panel(blade,sections,GOLD if element==1 else RED)
	for side: float in [-1.0,1.0]:
		panel(assembly,[[z-0.10,0.025,height-0.04,height+0.21,side*half_width],[z+0.64,0.025,height-0.025,height+0.27,side*half_width]],RED)
		link(assembly,Vector3(side*half_width,height+0.23,z+0.02),Vector3(side*half_width,height+0.28,z+0.57),0.012,GOLD)
		for i: int in range(4):
			socket(assembly,Vector3(side*(half_width+0.027),height+0.07,z+i*0.14),Vector3(side,0,0),BLACK)
	if not front:
		for side: float in [-1.0,1.0]:
			link(assembly,Vector3(side*0.22,0.35,z),Vector3(side*0.22,height,z+0.12),0.028,BLACK)
		label(assembly,"P16.1",Vector3(0,height+0.16,z+0.51),Vector3.ZERO,0.002)
	else:
		for side: float in [-1.0,1.0]:
			for station: float in [0.34,0.72,1.02]:
				# Visible brackets tie individual flap elements into an assembly.
				panel(assembly,[[z+0.03,0.013,height-0.02,height+0.07,side*station],[z+0.28,0.013,height-0.01,height+0.16,side*station],[z+0.55,0.013,height+0.03,height+0.21,side*station]],BLACK)
			for flap: int in range(3):
				link(assembly,Vector3(side*0.25,height+0.045+flap*0.047,z+0.05+flap*0.145),Vector3(side*0.98,height+0.06+flap*0.047,z+0.16+flap*0.145),0.006,BLACK)
			for i: int in range(3):
				socket(assembly,Vector3(side*0.73,height+0.19,z+0.36+i*0.075),Vector3.UP,BLACK)

func _wheel(side: float, z: float, rear: bool) -> void:
	var rotor := Node3D.new()
	rotor.name = ("RearWheel" if rear else "FrontWheel") + ("Left" if side<0 else "Right")
	rotor.position = Vector3(side*1.06,0.43,z)
	add_child(rotor)
	var width := 0.44 if rear else 0.36
	# Revolved tire profile rounds the shoulders instead of cylinder edges.
	var profile := [Vector2(-width*0.5,0.25),Vector2(-width*0.5,0.35),Vector2(-width*0.44,0.405),Vector2(-width*0.33,0.43),Vector2(width*0.33,0.43),Vector2(width*0.44,0.405),Vector2(width*0.5,0.35),Vector2(width*0.5,0.25)]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row: int in range(profile.size()-1):
		for segment: int in range(64):
			for index: Vector2i in [Vector2i(row,segment),Vector2i(row+1,segment),Vector2i(row+1,segment+1),Vector2i(row,segment),Vector2i(row+1,segment+1),Vector2i(row,segment+1)]:
				var point: Vector2 = profile[index.x]
				var angle := TAU*index.y/64.0
				tool.add_vertex(Vector3(point.x,cos(angle)*point.y,sin(angle)*point.y))
	tool.generate_normals()
	mesh_node(rotor,tool.commit(),mat(identity.garage_tire_color,0,0.84))
	for face: float in [-1.0,1.0]:
		var edge := width*0.5+0.002
		# Recessed black aero face: no spokes, chrome lip or flat hubcap.
		_lathe(rotor,[[edge-0.005,0.263],[edge+0.004,0.25],[edge-0.005,0.232],[edge-0.028,0.19],[edge-0.052,0.12],[edge-0.055,0.068],[edge-0.025,0.058]],face,mat(Color("272a30"),0.15,0.47))
		var nut := CylinderMesh.new()
		nut.top_radius = 0.057
		nut.bottom_radius = 0.057
		nut.height = 0.024
		nut.radial_segments = 6
		var hub := mesh_node(rotor,nut,mat(GOLD,0.65,0.34),Vector3(face*(edge-0.021),0,0))
		hub.rotation.z = PI/2
		link(rotor,Vector3(face*(edge-0.008),0,0),Vector3(face*(edge-0.003),0,0),0.024,BLACK)
		# LEGO tires already have their own moulded tread. The inherited red
		# sidewall ring sat outside that thicker profile, so omit it for LEGO.
		if not identity.prototype_name.ends_with("LEGO"):
			for start: float in [0.23,PI+0.23]:
				_lathe(rotor,[[edge+0.002,0.366],[edge+0.002,0.357]],face,mat(Color("d72c39"),0,0.60),start,start+2.2)
		for top: float in [-1.0,1.0]:
			var marking := Label3D.new()
			marking.text = identity.prototype_name+" / SLICK" if top>0 else identity.prototype_name
			marking.font_size = 42
			marking.pixel_size = 0.00045
			marking.modulate = Color("a8222d")
			marking.outline_size = 0
			marking.position = Vector3(face*(edge+0.002),top*0.322,0)
			marking.rotation.y = face*PI/2
			rotor.add_child(marking)

func _lathe(parent: Node3D, profile: Array, face: float, material: Material, start: float = 0.0, end: float = TAU) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row: int in range(profile.size()-1):
		for segment: int in range(96):
			var indices := [Vector2i(row,segment),Vector2i(row+1,segment),Vector2i(row+1,segment+1),Vector2i(row,segment),Vector2i(row+1,segment+1),Vector2i(row,segment+1)]
			if face<0:
				indices.reverse()
			for index: Vector2i in indices:
				var angle := lerpf(start,end,index.y/96.0)
				var p: Array = profile[index.x]
				tool.add_vertex(Vector3(face*p[0],cos(angle)*p[1],sin(angle)*p[1]))
	tool.index()
	tool.generate_normals()
	mesh_node(parent,tool.commit(),material)

func _cockpit() -> void:
	var interior := Node3D.new()
	interior.name = "HumanCockpit"
	add_child(interior)
	var floor := box(interior,Vector3(0,0.255,-0.05),Vector3(0.70,0.07,1.70),Color("12151b"))
	floor.name = "ClosedCockpitFloor"
	box(interior,Vector3(0,0.43,-0.77),Vector3(0.70,0.36,0.045),Color("12151b"))
	for side: float in [-1.0,1.0]:
		box(interior,Vector3(side*0.345,0.385,-0.03),Vector3(0.045,0.26,1.55),Color("20232a"))
		var leg := CapsuleMesh.new()
		leg.radius = 0.105
		leg.height = 0.88
		var limb := mesh_node(interior,leg,mat(Color("24262c"),0,0.94),Vector3(side*0.145,0.35,-0.12))
		limb.quaternion = Quaternion(Vector3.UP,Vector3(0,-0.10,-1).normalized())
	ellipsoid(interior,Vector3(0,0.38,0.26),Vector3(0.63,0.32,1.04),BLACK)
	wheel = Node3D.new()
	wheel.name = "SteeringWheel"
	wheel.position = Vector3(0,0.66,-0.43)
	interior.add_child(wheel)
	box(wheel,Vector3.ZERO,Vector3(0.40,0.22,0.055),BLACK)
	for side: float in [-1.0,1.0]:
		link(wheel,Vector3(side*0.235,-0.13,0.025),Vector3(side*0.235,0.13,0.025),0.034,BLACK)
		link(wheel,Vector3(side*0.20,0.10,0),Vector3(side*0.12,0.13,0),0.021,BLACK)
		for i: int in range(3):
			ellipsoid(wheel,Vector3(side*0.15,-0.065+i*0.061,0.036),Vector3(0.025,0.025,0.012),GOLD if i==1 else RED)
	box(wheel,Vector3(0,0.02,0.032),Vector3(0.235,0.132,0.005),Color("07121b"))
	label(wheel,"N",Vector3(0,0.02,0.038),Vector3.ZERO,0.0012)
	for i: int in range(9):
		ellipsoid(wheel,Vector3((i-4)*0.024,0.103,0.035),Vector3(0.012,0.009,0.008),GOLD if i<6 else RED)
	hands = Node3D.new()
	hands.name = "HumanGlovedHands"
	wheel.add_child(hands)
	for side: float in [-1.0,1.0]:
		var wrist := Vector3(side*0.265,-0.105,0.115)
		var elbow := Vector3(side*0.36,0.38,0.36)
		# Flatten the metacarpal area and taper into the wrist; small connected
		# phalanges curl around the grip rather than floating beside an oval palm.
		ellipsoid(hands,Vector3(side*0.268,-0.005,0.090),Vector3(0.081,0.110,0.036),Color("651c29"),0.94)
		ellipsoid(hands,Vector3(side*0.268,-0.048,0.082),Vector3(0.062,0.060,0.041),Color("651c29"),0.94)
		for finger: int in range(4):
			var y := 0.038-finger*0.025
			var tip_y := y-0.003
			_finger_segment(hands,Vector3(side*0.264,y,0.071),Vector3(side*0.228,y,0.060),0.0115,Color("741e2b"))
			_finger_segment(hands,Vector3(side*0.228,y,0.060),Vector3(side*0.218,tip_y,0.029),0.0105,Color("6b1b28"))
			_finger_segment(hands,Vector3(side*0.218,tip_y,0.029),Vector3(side*0.234,tip_y,0.010),0.009,Color("461a24"))
			# Fine fabric piping across each knuckle, not exposed LEGO joints.
			link(hands,Vector3(side*0.268,y-0.005,0.113),Vector3(side*0.284,y-0.005,0.112),0.0015,Color("a35b60"))
		_finger_segment(hands,Vector3(side*0.276,-0.047,0.102),Vector3(side*0.242,-0.071,0.100),0.016,Color("701e2c"))
		_finger_segment(hands,Vector3(side*0.242,-0.071,0.100),Vector3(side*0.216,-0.060,0.075),0.013,Color("701e2c"))
		_finger_segment(hands,Vector3(side*0.266,-0.056,0.088),wrist,0.038,Color("242730"))
		# Arms live in cockpit coordinates so exterior and eye-level views agree.
		var start := wheel.position+wrist
		var direction := start-elbow
		var sleeve := CapsuleMesh.new()
		sleeve.radius = 0.061
		sleeve.height = direction.length()+0.10
		var node := mesh_node(interior,sleeve,mat(Color("292b32"),0,0.92),(start+elbow)*0.5)
		node.quaternion = Quaternion(Vector3.UP,direction.normalized())

func _finger_segment(parent: Node3D, a: Vector3, b: Vector3, radius: float, color: Color) -> void:
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = a.distance_to(b)+radius*2.0
	mesh.radial_segments = 16
	mesh.rings = 6
	var node := mesh_node(parent,mesh,mat(color,0,0.94),(a+b)*0.5)
	node.quaternion = Quaternion(Vector3.UP,(b-a).normalized())
