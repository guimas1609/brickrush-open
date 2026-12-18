extends Node3D

## Brick built motorcycle with independently animated wheel and steering groups.
var identity: PrototypeIdentity
var model: Node3D
var front_steer: Node3D
var front_wheel: Node3D
var rear_wheel: Node3D
var rider: Node3D
var helmet: Node3D
var eye_camera_layer := 1 << 20
var mirror_camera_layer := 1 << 19
var previous_heading := 0.0
var wrist_groups: Array[Node3D] = []
var forearms: Array[MeshInstance3D] = []
var forearm_elbows: Array[Vector3] = []
var forearm_radii: Array[float] = []

func _ready() -> void:
	model = Node3D.new()
	model.name = "MototaxiLegoDetail"
	add_child(model)
	model.position.y=.065 # Raises axle center to the tire radius while retaining ground contact.
	_build_bike()
	_build_rider()

func _build_bike() -> void:
	var g := preload("res://scripts/lego_geometry.gd").new()
	var red: Color = identity.primary
	var graphite := Color("343d45")
	var black := Color("151a20")
	var steel := Color("87939a")
	var silver := Color("bbc2c4")
	var amber := Color("f2a331")
	# The visual chassis follows the reference's compact 1.46 m wheelbase.
	front_steer = Node3D.new(); front_steer.name = "SteeringFork"; front_steer.position = Vector3(0,.31,-.73); model.add_child(front_steer)
	front_wheel = _make_wheel(front_steer, identity.garage_tire_color, graphite, 0.0)
	rear_wheel = _make_wheel(model, identity.garage_tire_color, graphite, .73)
	front_wheel.name = "FrontWheelVisual"; rear_wheel.name = "RearWheelVisual"
	# Central spine and an exposed finned single-cylinder engine.
	g.brick(Vector3(0,.52,.02),Vector3(.12,.13,1.17),black)
	g.brick(Vector3(0,.43,.08),Vector3(.31,.28,.34),graphite)
	g.brick(Vector3(0,.34,.08),Vector3(.37,.09,.33),black)
	for side in [-1.0,1.0]:
		# Technic side beams are built from rails and eyelets. The centres remain genuinely open.
		_technic_beam(model,Vector3(side*.205,.38,.04),-.49,.61,6,graphite,side)
		# Diagonal frame tubes triangulate the steering head and rear swing arm.
		_add_rod(model,Vector3(side*.205,.40,.50),Vector3(side*.17,.69,-.49),.037,black)
		_add_rod(model,Vector3(side*.205,.40,-.49),Vector3(side*.14,.64,-.69),.038,black)
		_add_rod(model,Vector3(side*.205,.38,.55),Vector3(side*.17,.30,.73),.036,steel)
		# Cylinder cooling fins and round crank case cover.
		g.brick(Vector3(side*.17,.44,.08),Vector3(.06,.25,.25),steel)
		for y in [.345,.392,.439,.486,.533]: g.brick(Vector3(side*.205,y,.08),Vector3(.018,.023,.28),silver)
		var cover:=MeshInstance3D.new(); var cover_mesh:=CylinderMesh.new(); cover_mesh.top_radius=.115; cover_mesh.bottom_radius=.115; cover_mesh.height=.035; cover_mesh.radial_segments=24
		cover.mesh=cover_mesh; cover.rotation.z=PI*.5; cover.position=Vector3(side*.233,.41,.08); cover.material_override=mat(Color("aeb7ba"),true); model.add_child(cover)
		for bolt in range(6):
			var angle:=TAU*float(bolt)/6.0
			g.stud(Vector3(side*.255,.41+cos(angle)*.083,.08+sin(angle)*.083),.011,.012,Color("d8dcda"),Vector3.RIGHT*side)
		g.stud(Vector3(side*.255,.41,.08),.087,.018,Color("7b858b"),Vector3.RIGHT*side)
		# Foot controls and exhaust with a visible silencer under the engine.
		_add_rod(model,Vector3(side*.28,.31,.23),Vector3(side*.27,.30,.43),.025,steel)
		_add_rod(model,Vector3(side*.20,.39,.16),Vector3(side*.22,.27,.47),.022,Color("a8afb1"))
	# Compact seat and a squared tubular luggage carrier.
	g.brick(Vector3(0,.67,.40),Vector3(.31,.075,.43),Color("20262c"))
	g.brick(Vector3(0,.70,.68),Vector3(.29,.065,.20),Color("20262c"),Basis(Vector3.RIGHT,-.08))
	for side in [-1.0,1.0]:
		_add_rod(model,Vector3(side*.15,.68,.59),Vector3(side*.17,.82,.88),.026,black)
		_add_rod(model,Vector3(side*.17,.82,.88),Vector3(side*.17,.82,1.01),.026,black)
		_add_rod(model,Vector3(side*.17,.82,1.01),Vector3(-side*.17,.82,1.01),.026,black)
	# Rounded faceted fuel tank: a low-poly shell under a narrow raised spine and side studs.
	var tank:=MeshInstance3D.new(); tank.name="FacetedRedFuelTank"; var tank_mesh:=SphereMesh.new()
	tank_mesh.radius=.5; tank_mesh.height=.55; tank_mesh.radial_segments=12; tank_mesh.rings=7
	tank.mesh=tank_mesh; tank.position=Vector3(0,.775,-.12); tank.scale=Vector3(.42,.24,.40); tank.material_override=mat(red); model.add_child(tank)
	g.brick(Vector3(0,.895,-.14),Vector3(.27,.038,.21),red,Basis(Vector3.RIGHT,-.06))
	for side in [-1.0,1.0]:
		g.brick(Vector3(side*.19,.76,-.12),Vector3(.025,.10,.25),red,Basis(Vector3.RIGHT,-.08))
		for z in [-.235,-.155,-.075,.005]: g.stud(Vector3(side*.212,.765,z),.029,.02,red,Vector3.RIGHT*side)
	var filler:=MeshInstance3D.new(); var filler_mesh:=CylinderMesh.new(); filler_mesh.top_radius=.046; filler_mesh.bottom_radius=.046; filler_mesh.height=.018; filler_mesh.radial_segments=20
	filler.mesh=filler_mesh; filler.position=Vector3(0,.932,-.14); filler.material_override=mat(Color("626c72"),true); model.add_child(filler)
	# Rear mudguard, narrow tail lamp, plate and amber side reflectors.
	for i in range(9):
		var a:=lerpf(-.48,.48,float(i)/8.0)
		g.brick(Vector3(0,.31+cos(a)*.37,.73+sin(a)*.37),Vector3(.25,.045,.075),red,Basis(Vector3.RIGHT,a))
	g.brick(Vector3(0,.72,.965),Vector3(.21,.13,.07),Color("b92228"))
	g.brick(Vector3(0,.64,1.015),Vector3(.16,.10,.045),Color("e43b36"))
	for side in [-1.0,1.0]:
		g.brick(Vector3(side*.17,.66,.89),Vector3(.045,.08,.07),amber)
	# Front mudguard, fork legs, headlight, indicators.
	for i in range(9):
		var a:=lerpf(-.52,.52,float(i)/8.0)
		g.brick(Vector3(0,.31+cos(a)*.38,-.73+sin(a)*.38),Vector3(.26,.047,.075),red,Basis(Vector3.RIGHT,a))
	for side in [-1.0,1.0]:
		_add_rod(model,Vector3(side*.125,.35,-.68),Vector3(side*.125,.77,-.37),.034,steel)
		g.brick(Vector3(side*.125,.34,-.68),Vector3(.075,.13,.10),graphite)
		g.brick(Vector3(side*.24,.76,-.48),Vector3(.08,.055,.07),amber)
	# Headlamp assembly sits forward of the steering stem, with a clear lens and metal bezel.
	g.brick(Vector3(0,.78,-.55),Vector3(.27,.09,.08),black)
	var lamp:=MeshInstance3D.new(); var lens:=CylinderMesh.new(); lens.top_radius=.115; lens.bottom_radius=.115; lens.height=.045; lens.radial_segments=28
	lamp.name="RoundHeadlampLens"; lamp.mesh=lens; lamp.rotation.x=-PI*.5; lamp.position=Vector3(0,.47,-.035)
	var lens_mat:=mat(Color("e5edf0")); lens_mat.roughness=.16; lens_mat.metallic=.12; lens_mat.emission_enabled=true; lens_mat.emission=Color("9baeb4"); lens_mat.emission_energy_multiplier=.38
	lamp.material_override=lens_mat; front_steer.add_child(lamp)
	var rim:=MeshInstance3D.new(); var ring:=TorusMesh.new(); ring.inner_radius=.112; ring.outer_radius=.135; ring.rings=20; ring.ring_segments=12
	rim.mesh=ring; rim.rotation.x=PI*.5; rim.position=Vector3(0,.47,-.064); rim.material_override=mat(Color("aeb7ba"),true); front_steer.add_child(rim)
	# Twin rear coil-over shocks with separate visible springs and anchor points.
	for side in [-1.0,1.0]:
		_add_rod(model,Vector3(side*.155,.32,.68),Vector3(side*.17,.66,.48),.022,steel)
		for turn in range(7):
			var coil:=MeshInstance3D.new(); var coil_mesh:=TorusMesh.new(); coil_mesh.inner_radius=.026; coil_mesh.outer_radius=.043; coil_mesh.rings=10; coil_mesh.ring_segments=8
			coil.mesh=coil_mesh; coil.position=Vector3(side*.17,.365+float(turn)*.041,.64-float(turn)*.019); coil.rotation.x=PI*.5; coil.material_override=mat(Color("b3bbbd"),true); model.add_child(coil)
	# Low handlebar sits nearer the rider; mirrored grips and stalks remain on the steering pivot.
	var steering:=Node3D.new(); steering.name="HandlebarAndMirrors"; steering.position=Vector3(0,.70,.33); front_steer.add_child(steering)
	var hg:=preload("res://scripts/lego_geometry.gd").new(); var mg:=preload("res://scripts/lego_geometry.gd").new()
	hg.stud(Vector3.ZERO,.028,.54,graphite,Vector3.RIGHT)
	for side in [-1.0,1.0]:
		hg.stud(Vector3(side*.24,-.01,0),.040,.13,Color("22282e"),Vector3.RIGHT)
		hg.stud(Vector3(side*.18,-.01,0),.029,.018,steel,Vector3.RIGHT)
		_add_rod(steering,Vector3(side*.23,.02,0),Vector3(side*.34,.19,-.035),.018,black)
		mg.brick(Vector3(side*.34,.20,-.04),Vector3(.14,.075,.04),black)
		mg.brick(Vector3(side*.34,.20,-.066),Vector3(.10,.046,.012),Color("75aebd"))
	hg.brick(Vector3(0,-.18,-.04),Vector3(.075,.35,.07),steel,Basis(Vector3.RIGHT,-.12))
	hg.finish(steering,"HandlebarBricks",self)
	for mesh in mg.finish(steering,"MirrorBricks",self): mesh.layers=mirror_camera_layer
	g.finish(model,"BikeFrameBricks",self)

func _technic_beam(parent: Node3D, center: Vector3, start_z: float, end_z: float, holes: int, color: Color, side: float) -> void:
	var length:=end_z-start_z
	var y:=center.y; var x:=center.x
	var geo:=preload("res://scripts/lego_geometry.gd").new()
	# Upper and lower webs leave a real circular opening at every stud interval.
	geo.brick(Vector3(x,y+.047,(start_z+end_z)*.5),Vector3(.075,.032,length+.10),color)
	geo.brick(Vector3(x,y-.047,(start_z+end_z)*.5),Vector3(.075,.032,length+.10),color)
	var step:=length/float(holes-1)
	for i in range(holes):
		var z:=start_z+step*float(i)
		if i<holes-1: geo.brick(Vector3(x,y,z+step*.5),Vector3(.075,.023,.055),color)
		var eye:=MeshInstance3D.new(); var ring:=TorusMesh.new(); ring.inner_radius=.027; ring.outer_radius=.050; ring.rings=14; ring.ring_segments=10
		eye.mesh=ring; eye.rotation.y=PI*.5; eye.position=Vector3(x+side*.041,y,z); eye.material_override=mat(color,true); parent.add_child(eye)
	for node in geo.finish(parent,"OpenTechnicBeam",self): node.material_override=mat(color,true)

func _add_open_helmet_shell(parent: Node3D, center: Vector3, radius: float, color: Color) -> void:
	var tool:=SurfaceTool.new(); tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings:=24; var sectors:=64; var max_polar:=2.12; var max_azimuth:=2.25
	for ring in range(rings):
		var t0:=.035+(max_polar-.035)*float(ring)/float(rings)
		var t1:=.035+(max_polar-.035)*float(ring+1)/float(rings)
		for sector in range(sectors):
			var a0:=-max_azimuth+2.0*max_azimuth*float(sector)/float(sectors)
			var a1:=-max_azimuth+2.0*max_azimuth*float(sector+1)/float(sectors)
			var p00:=_helmet_point(center,radius,t0,a0); var p10:=_helmet_point(center,radius,t1,a0)
			var p11:=_helmet_point(center,radius,t1,a1); var p01:=_helmet_point(center,radius,t0,a1)
			_add_shell_triangle(tool,p00,p10,p11,center)
			_add_shell_triangle(tool,p00,p11,p01,center)
	var mesh:=tool.commit(); var shell:=MeshInstance3D.new(); shell.name="OpenCurvedHelmetShell"; shell.mesh=mesh
	shell.material_override=mat(color); (shell.material_override as StandardMaterial3D).cull_mode=BaseMaterial3D.CULL_DISABLED; parent.add_child(shell)

func _helmet_point(center: Vector3, radius: float, polar: float, azimuth: float) -> Vector3:
	return center+Vector3(radius*sin(polar)*sin(azimuth),radius*cos(polar),radius*sin(polar)*cos(azimuth))

func _add_shell_triangle(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, center: Vector3) -> void:
	var points: Array[Vector3]=[a,b,c]
	if (b-a).cross(c-a).dot((a+b+c)/3.0-center)<0.0: points=[a,c,b]
	for point in points:
		tool.set_normal((point-center).normalized()); tool.add_vertex(point)
func _add_rod(parent: Node3D, from: Vector3, to: Vector3, radius: float, color: Color) -> MeshInstance3D:
	var rod:=MeshInstance3D.new(); var mesh:=CylinderMesh.new(); mesh.top_radius=radius; mesh.bottom_radius=radius; mesh.height=from.distance_to(to); mesh.radial_segments=10
	rod.mesh=mesh; rod.position=(from+to)*.5; rod.basis=Basis(Quaternion(Vector3.UP,(to-from).normalized())); rod.material_override=mat(color,true); parent.add_child(rod); return rod

func _make_wheel(parent: Node3D, rubber: Color, hub_color: Color, z: float) -> Node3D:
	var pivot := Node3D.new(); pivot.name = "FrontWheelVisual" if z < 0.0 else "RearWheelVisual"
	if parent == model: pivot.position = Vector3(0,.31,z)
	parent.add_child(pivot)
	var tire := MeshInstance3D.new(); tire.name = "Tire"
	var torus := TorusMesh.new(); torus.inner_radius=.285; torus.outer_radius=.375; torus.rings=28; torus.ring_segments=18
	tire.mesh=torus; tire.rotation.z=PI*.5; tire.material_override=mat(rubber); pivot.add_child(tire)
	# Fine street tread, with an open graphite rim and eight visible spokes.
	var tread_geo := preload("res://scripts/lego_geometry.gd").new()
	for i in range(32):
		var a := TAU*float(i)/32.0
		# Wider, staggered tread blocks read clearly at race camera distance.
		tread_geo.brick(Vector3(0,cos(a)*.371,sin(a)*.371),Vector3(.078,.024,.052),rubber,Basis(Vector3.RIGHT,-a))
	# The tread mesh is local to a rolling node.
	var tread := Node3D.new(); tread.name="TreadBlocks"; pivot.add_child(tread)
	tread_geo.finish(tread,"TireTread",self)
	var rim:=MeshInstance3D.new(); var rim_mesh:=TorusMesh.new(); rim_mesh.inner_radius=.252; rim_mesh.outer_radius=.292; rim_mesh.rings=24; rim_mesh.ring_segments=16
	rim.mesh=rim_mesh; rim.rotation.z=PI*.5; rim.material_override=mat(hub_color,true); pivot.add_child(rim)
	var hub := MeshInstance3D.new(); var cylinder:=CylinderMesh.new(); cylinder.top_radius=.075; cylinder.bottom_radius=.075; cylinder.height=.18; cylinder.radial_segments=16
	hub.mesh=cylinder; hub.rotation.z=PI*.5; hub.material_override=mat(hub_color,true); pivot.add_child(hub)
	for side in [-1.0,1.0]:
		for i in range(8):
			var a:=TAU*float(i)/8.0
			var spoke:=MeshInstance3D.new(); var beam:=BoxMesh.new(); beam.size=Vector3(.022,.30,.025)
			spoke.mesh=beam; spoke.position=Vector3(side*.055,cos(a)*.145,sin(a)*.145); spoke.rotation.x=-a
			spoke.material_override=mat(Color("626c72"),true); pivot.add_child(spoke)
	for side in [-1.0,1.0]:
		var cap:=MeshInstance3D.new(); var cap_mesh:=CylinderMesh.new(); cap_mesh.top_radius=.043; cap_mesh.bottom_radius=.043; cap_mesh.height=.018; cap_mesh.radial_segments=16
		cap.mesh=cap_mesh; cap.rotation.z=PI*.5; cap.position.x=side*.09; cap.material_override=mat(Color("242a2f")); pivot.add_child(cap)
	return pivot

func _build_rider() -> void:
	rider=Node3D.new(); rider.name="LegoMotoTaxiRider"; model.add_child(rider)
	var g:=preload("res://scripts/lego_geometry.gd").new()
	var clothing: Color=identity.pilot_suit
	var dark:=Color("20262c"); var yellow:=Color("d9ed32"); var skin:=Color("ecc137")
	# Seated minifigure hips, compact torso and articulated LEGO-style legs.
	g.brick(Vector3(0,.80,.31),Vector3(.36,.17,.28),dark)
	g.brick(Vector3(0,1.06,.08),Vector3(.32,.32,.23),clothing,Basis(Vector3.RIGHT,-.10))
	var vest_geo:=preload("res://scripts/lego_geometry.gd").new()
	if identity.pilot_outfit==0:
		for side in [-1.0,1.0]:
			var strap_angle: float = -side*.43
			vest_geo.brick(Vector3(side*.058,1.075,-.051),Vector3(.042,.245,.012),yellow,Basis(Vector3.BACK,strap_angle))
			vest_geo.brick(Vector3(side*.058,1.075,.207),Vector3(.042,.245,.012),yellow,Basis(Vector3.BACK,strap_angle))
		vest_geo.brick(Vector3(0,.945,-.052),Vector3(.29,.038,.012),yellow)
		vest_geo.brick(Vector3(0,.945,.208),Vector3(.29,.038,.012),yellow)
	# Upper arms angle down and back; short forearms bend toward the nearby grips.
	for side in [-1.0,1.0]:
		var shoulder:=Vector3(side*.16,1.17,.04)
		var elbow:=Vector3(side*.235,1.065,-.14)
		var wrist_target:=Vector3(side*.24,1.0,-.40)
		_add_limb(rider,shoulder,elbow,.064,clothing)
		var elbow_joint:=MeshInstance3D.new(); var joint_mesh:=SphereMesh.new(); joint_mesh.radius=.068; joint_mesh.height=.136
		elbow_joint.mesh=joint_mesh; elbow_joint.position=elbow; elbow_joint.material_override=mat(clothing); rider.add_child(elbow_joint)
		forearms.append(_add_limb(rider,elbow,wrist_target,.055,clothing)); forearm_elbows.append(elbow); forearm_radii.append(.055)
		# Wrist origin follows the relocated bar; palm centre matches the grip point.
		var wrist:=Node3D.new(); wrist.position=Vector3(0,1.0,-.40); rider.add_child(wrist); wrist_groups.append(wrist)
		var cuff:=MeshInstance3D.new(); var cuff_mesh:=CylinderMesh.new(); cuff_mesh.top_radius=.073; cuff_mesh.bottom_radius=.073; cuff_mesh.height=.055; cuff_mesh.radial_segments=12
		cuff.mesh=cuff_mesh; cuff.rotation.z=PI*.5; cuff.position=Vector3(side*.24,-.01,0); cuff.material_override=mat(Color("e9b921")); wrist.add_child(cuff)
		var hand:=MeshInstance3D.new(); var hand_mesh:=BoxMesh.new(); hand_mesh.size=Vector3(.105,.105,.11)
		hand.mesh=hand_mesh; hand.position=Vector3(side*.24,-.01,0); hand.material_override=mat(skin); wrist.add_child(hand)
		# Bent, block-built legs straddle the narrow seat; boots land on the pegs.
		var thigh:=Vector3(side*.135,.75,.25); var knee:=Vector3(side*.15,.63,.02); var ankle:=Vector3(side*.20,.43,-.01)
		g.brick((thigh+knee)*.5,Vector3(.14,.25,.19),dark,Basis(Vector3.RIGHT,.52))
		_add_limb(rider,knee,ankle,.067,dark)
		var boot:=MeshInstance3D.new(); var boot_mesh:=BoxMesh.new(); boot_mesh.size=Vector3(.13,.11,.20)
		boot.mesh=boot_mesh; boot.position=Vector3(side*.20,.405,-.045); boot.material_override=mat(Color("181d21")); rider.add_child(boot)
	if identity.pilot_outfit==0: vest_geo.finish(rider,"ReflectiveMotoTaxiVest",self)
	g.brick(Vector3(0,1.26,.055),Vector3(.09,.075,.09),Color("d5b12b"))
	g.finish(rider,"RiderBodyBricks",self)
	# Neck post and LEGO head with a clear, open-face street helmet.
	helmet=Node3D.new(); helmet.name="HelmetAndHead"; helmet.position=Vector3(0,1.39,-.035); rider.add_child(helmet)
	var face:=MeshInstance3D.new(); var face_mesh:=BoxMesh.new(); face_mesh.size=Vector3(.18,.14,.045)
	face.mesh=face_mesh; face.position=Vector3(0,-.012,-.15); face.material_override=mat(Color("edc634")); helmet.add_child(face)
	var eyes:=preload("res://scripts/lego_geometry.gd").new()
	for side in [-1.0,1.0]: eyes.brick(Vector3(side*.046,.005,-.176),Vector3(.018,.026,.010),Color("15191c"))
	eyes.brick(Vector3(0,-.04,-.177),Vector3(.046,.008,.008),Color("9b642d")); eyes.finish(helmet,"MotoTaxiHelmetFace",self)
	# Curved hard-shell helmet leaves a large lower-front sector open around the face.
	_add_open_helmet_shell(helmet,Vector3(0,.02,.035),.215,identity.pilot_helmet)
	for side in [-1.0,1.0]:
		var hinge:=MeshInstance3D.new(); var hinge_mesh:=CylinderMesh.new(); hinge_mesh.top_radius=.058; hinge_mesh.bottom_radius=.058; hinge_mesh.height=.032; hinge_mesh.radial_segments=24
		hinge.mesh=hinge_mesh; hinge.rotation.z=PI*.5; hinge.position=Vector3(side*.196,.005,.045); hinge.material_override=mat(identity.pilot_helmet); helmet.add_child(hinge)
		_add_rod(helmet,Vector3(side*.145,.045,-.105),Vector3(side*.14,-.055,-.14),.024,identity.pilot_helmet)
	_add_rod(helmet,Vector3(-.14,.065,-.135),Vector3(0,.085,-.16),.022,identity.pilot_helmet)
	_add_rod(helmet,Vector3(0,.085,-.16),Vector3(.14,.065,-.135),.022,identity.pilot_helmet)
	_add_rod(helmet,Vector3(-.13,-.09,-.125),Vector3(0,-.11,-.17),.025,identity.pilot_helmet)
	_add_rod(helmet,Vector3(0,-.11,-.17),Vector3(.13,-.09,-.125),.025,identity.pilot_helmet)
	for mesh in helmet.find_children("*","MeshInstance3D",true,false): mesh.layers=mirror_camera_layer

func _add_limb(parent: Node3D, from: Vector3, to: Vector3, radius: float, color: Color) -> MeshInstance3D:
	var limb:=MeshInstance3D.new()
	var mesh:=CapsuleMesh.new(); mesh.radius=radius; mesh.height=from.distance_to(to)+radius*2.0
	limb.mesh=mesh; limb.position=(from+to)*.5
	limb.basis=Basis(Quaternion(Vector3.UP,(to-from).normalized()))
	limb.material_override=mat(color); parent.add_child(limb)
	return limb
func _update_limb(limb: MeshInstance3D, from: Vector3, to: Vector3, radius: float) -> void:
	var mesh:=limb.mesh as CapsuleMesh
	mesh.height=from.distance_to(to)+radius*2.0
	limb.position=(from+to)*.5
	limb.basis=Basis(Quaternion(Vector3.UP,(to-from).normalized()))

func forearm_contact_error(index: int) -> float:
	var side:= -1.0 if index==0 else 1.0
	var mesh:=forearms[index].mesh as CapsuleMesh
	var endpoint:=forearms[index].to_global(Vector3.UP*(mesh.height*.5-forearm_radii[index]))
	return endpoint.distance_to(wrist_groups[index].to_global(Vector3(side*.24,-.01,0)))
func mat(color: Color, metallic := false) -> StandardMaterial3D:
	var material:=StandardMaterial3D.new(); material.albedo_color=color; material.metallic=.48 if metallic else 0.; material.roughness=.34
	return material

func animate(car: RacingCar, delta: float) -> void:
	var speed := car.linear_velocity.length()
	var lean_target := -car.steer*clampf(speed/8.0,0.0,1.0)*.18
	model.rotation.z=lerp_angle(model.rotation.z,lean_target,1.0-exp(-5.0*delta))
	front_steer.rotation.y=lerp_angle(front_steer.rotation.y,car.steer*.32,1.0-exp(-10.0*delta))
	for i in wrist_groups.size():
		wrist_groups[i].rotation.y=front_steer.rotation.y
		var side:= -1.0 if i==0 else 1.0
		var grip:=rider.to_local(wrist_groups[i].to_global(Vector3(side*.24,-.01,0)))
		_update_limb(forearms[i],forearm_elbows[i],grip,forearm_radii[i])
	for wheel in [front_wheel,rear_wheel]:
		wheel.rotation.x-=speed*delta/.305

func camera_eye() -> Vector3:
	return model.position+Vector3(0,1.33,.08)

func hide_head_for_eye_camera(cameras: RacingCameras) -> void:
	cameras.cockpit.cull_mask &= ~eye_camera_layer
	cameras.cockpit.cull_mask &= ~mirror_camera_layer
	for mesh in helmet.find_children("*","MeshInstance3D",true,false): mesh.layers=mirror_camera_layer
