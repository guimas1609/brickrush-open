extends "res://scripts/cockpit.gd"

var arms: Array[Node3D] = []
var dashboard_view: SubViewport
var pilot_materials: Array[StandardMaterial3D] = []

func _ready() -> void:
	name = "CockpitInterior"
	car = get_parent() as RacingCar
	# Interior, hands and camera share the same interpolated chassis pose.
	# This subtree is animated on render frames, rather than interpolated twice.
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var red := Color("b90812")
	var black := Color("090d13")
	RacingGeometry.box(self,Vector3(0.98,0.05,1.5),Vector3(0,-0.30,0),Color("0d1219"))
	for side: float in [-1.0,1.0]:
		RacingGeometry.box(self,Vector3(0.10,0.26,0.60),Vector3(side*0.45,-0.16,0.25),Color("151e29"))
	var interior := BrickAssembly.new()
	add_child(interior)
	# Smooth moulded cockpit panels, with only a few exposed connectors.
	for side: float in [-1.0,1.0]:
		for segment: int in range(5):
			interior.brick(Vector3(side*0.59,0.02,-0.92+segment*0.33),Vector3(0.16,0.10,0.325),red,false)
			interior.brick(Vector3(side*0.70,-0.035,-0.92+segment*0.33),Vector3(0.065,0.14,0.325),Color("e9e8df"),false)
		interior.brick(Vector3(side*0.59,0.08,0.40),Vector3(0.16,0.02,0.16),red,true)
	interior.finish()
	wheel = Node3D.new()
	wheel.position = Vector3(0,-0.025,-0.54)
	add_child(wheel)
	var steering := BrickAssembly.new()
	wheel.add_child(steering)
	var gloves := BrickAssembly.new()
	gloves.name = "PilotGloves"
	wheel.add_child(gloves)
	var ivory := Color("e4dfcf")
	var suit := Color("17324c")
	var graphite := Color("222b34")
	for x: int in range(-4,5):
		for y: int in range(-4,5):
			steering.brick(Vector3(x*0.068,y*0.047,0), Vector3(0.066,0.045,0.055), black, false)
	for side: float in [-1.0,1.0]:
		for y: int in range(-3,4):
			steering.brick(Vector3(side*0.32,y*0.052,0.025),Vector3(0.075,0.05,0.08),black,false)
		# Separate palm, four curled fingers, thumb and cuff form a readable glove.
		gloves.brick(Vector3(side*0.336,-0.008,0.100),Vector3(0.091,0.128,0.048),ivory,false)
		gloves.brick(Vector3(side*0.343,0.014,0.127),Vector3(0.045,0.058,0.007),suit,false)
		for finger: int in range(4):
			for segment: int in range(3):
				gloves.brick(Vector3(side*(0.30-segment*0.018),(finger-1.5)*0.029,0.112-segment*0.016),Vector3(0.023,0.025,0.026),graphite if segment == 2 else ivory,false)
		for segment: int in range(3):
			gloves.brick(Vector3(side*(0.318-segment*0.017),-0.078+segment*0.018,0.14),Vector3(0.031,0.025,0.029),ivory,false,Basis(Vector3.FORWARD,side*0.7))
		gloves.brick(Vector3(side*0.33,-0.096,0.100),Vector3(0.102,0.033,0.055),graphite,false)
		gloves.brick(Vector3(side*0.33,-0.096,0.131),Vector3(0.074,0.010,0.006),Color("539aa9"),false)
	for side: float in [-1.0,1.0]:
		for i: int in range(6):
			var colors: Array[Color] = [Color("298dce"),Color("d4ac23"),Color("b8272b"),Color("4e9b6d"),Color("c96618"),Color("b1b6b8")]
			var knob := MeshInstance3D.new()
			var knob_mesh := CylinderMesh.new()
			knob_mesh.top_radius = 0.019
			knob_mesh.bottom_radius = 0.022
			knob_mesh.height = 0.015
			knob_mesh.radial_segments = 12
			knob.mesh = knob_mesh
			knob.rotation.x = PI/2
			knob.position = Vector3(side*0.253,0.15-i*0.058,0.05)
			knob.material_override = BrickAssembly.plastic(colors[i])
			wheel.add_child(knob)
	steering.finish()
	gloves.finish()
	_fabric_finish(gloves)
	dashboard_view = SubViewport.new()
	dashboard_view.size = Vector2i(512,340)
	dashboard_view.transparent_bg = false
	dashboard_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(dashboard_view)
	var drawing := preload("res://scripts/driver_dashboard.gd").new()
	drawing.car = car
	dashboard_view.add_child(drawing)
	var screen := MeshInstance3D.new()
	var plane := QuadMesh.new()
	plane.size = Vector2(0.43,0.285)
	screen.mesh = plane
	screen.position = Vector3(0,0.028,0.041)
	var screen_material := StandardMaterial3D.new()
	screen_material.albedo_texture = dashboard_view.get_texture()
	screen_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	screen.material_override = screen_material
	wheel.add_child(screen)
	for side: float in [-1.0,1.0]:
		var arm := Node3D.new()
		add_child(arm)
		arms.append(arm)
		var bricks := BrickAssembly.new()
		arm.add_child(bricks)
		for i: int in range(10):
			var width := lerpf(0.042,0.030,float(i)/9.0)
			for row: int in range(3):
				bricks.brick(Vector3((row-1)*width,float(i)*0.05,0),Vector3(width-0.001,0.048,lerpf(0.10,0.075,float(i)/9.0)),Color("bbc7ca") if row == 0 else suit,false)
		bricks.finish()
		_fabric_finish(bricks)

func _fabric_finish(assembly: BrickAssembly) -> void:
	for child: Node in assembly.get_children():
		if child is GeometryInstance3D:
			var fabric := child.material_override.duplicate() as StandardMaterial3D
			fabric.roughness = 0.88
			fabric.metallic_specular = 0.18
			fabric.clearcoat_enabled = false
			fabric.normal_enabled = false
			child.material_override = fabric
			pilot_materials.append(fabric)

func _process(delta: float) -> void:
	global_transform = car.get_global_transform_interpolated() * Transform3D(Basis.IDENTITY,Vector3(0,0,-0.25))
	wheel.rotation.z = lerp_angle(wheel.rotation.z,car.steer*2.6,1-exp(-15.0*delta))
	for i: int in range(2):
		var side := -1.0 if i == 0 else 1.0
		var shoulder := Vector3(side*0.49,-0.25,0.47)
		var hand := wheel.transform * Vector3(side*0.32,-0.02,0.105)
		var direction := hand-shoulder
		arms[i].transform = Transform3D(Basis(Quaternion(Vector3.UP,direction.normalized())).scaled_local(Vector3(1,direction.length()/0.45,1)),shoulder)
