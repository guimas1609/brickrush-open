extends "res://scripts/p163_model.gd"

var connector_materials: Dictionary = {}
func connector_beam(parent: Node3D,label_name: String,a: Vector3,b: Vector3,color: Color = BLACK,cell_size: float = .15) -> void:
	var delta := b-a
	var count := maxi(1,roundi(delta.length()/cell_size))
	var mesh: Mesh = preload("res://assets/models/technic_cell.res")
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = mesh
	multi.instance_count = count
	var orientation := Basis.looking_at(delta.normalized(),Vector3.FORWARD if absf(delta.normalized().dot(Vector3.UP))>.95 else Vector3.UP)
	for i in range(count):
		multi.set_instance_transform(i,Transform3D(orientation.scaled_local(Vector3(.085,.125,delta.length()/count*.98)),a.lerp(b,(i+.5)/count)))
	var node := MultiMeshInstance3D.new()
	node.name = label_name
	node.multimesh = multi
	var key := str(color)
	if not connector_materials.has(key):
		var finish := mat(color).duplicate() as StandardMaterial3D
		finish.cull_mode = BaseMaterial3D.CULL_DISABLED
		finish.roughness = .36
		connector_materials[key] = finish
	node.material_override = connector_materials[key]
	parent.add_child(node)

func axle_pin(parent: Node3D,at: Vector3,axis: Vector3,color: Color) -> void:
	link(parent,at-axis*.027,at+axis*.027,.027,color)
	socket(parent,at+axis*.03,axis,BLACK)

func _floor() -> void:
	super._floor()
	for side: float in [-1.0,1.0]:
		connector_beam(exterior,"TechnicFloorRail",Vector3(side*.85,.30,-.72),Vector3(side*.85,.30,1.35),BLACK)
		connector_beam(exterior,"CockpitLongeron",Vector3(side*.43,.58,-.75),Vector3(side*.43,.58,.88),BLACK)
		for i in range(4):
			axle_pin(exterior,Vector3(side*.89,.30,-.5+i*.48),Vector3(side,0,0),GOLD if i%3==0 else Color("4b535b"))

func _front_nose() -> void:
	var nose := Node3D.new()
	nose.name = "TechnicNoseAssembly"
	exterior.add_child(nose)
	panel(nose,[[-2.91,.10,.30,.39,0],[-2.58,.14,.31,.43,0],[-2.12,.18,.33,.49,0],[-1.65,.23,.34,.55,0],[-1.18,.30,.33,.61,0],[-.78,.38,.32,.66,0]],RED)
	if identity.prototype_name.begins_with("C19"):
		panel(nose,[[-2.93,.09,.32,.395,0],[-2.60,.13,.34,.438,0]],GOLD)
	for side: float in [-1.0,1.0]:
		connector_beam(nose,"NoseSpar",Vector3(side*.12,.29,-2.70),Vector3(side*.25,.35,-.88),BLACK)
		for item: Vector3 in [Vector3(.18,.43,-2.1),Vector3(.30,.51,-1.2)]:
			axle_pin(nose,Vector3(side*item.x,item.y,item.z),Vector3(side,0,0),BLACK)
	label(nose,identity.prototype_name,Vector3(0,.56,-1.55),Vector3(-PI/2-.12,0,0),.0011)

func _sidepod(side: float) -> void:
	var pod := Node3D.new()
	pod.name = "TechnicSidepodLeft" if side<0 else "TechnicSidepodRight"
	exterior.add_child(pod)
	var outer: float = (1.095 if identity.prototype_name.begins_with("C19") else 1.065)*.88
	var sections: Array = [[-.54,.21,.49,.8075,side*(outer-.21)],[-.28,.26,.39,.79,side*(outer-.26)],[.15,.25,.36,.735,side*(outer-.27)],[.55,.21,.34,.65,side*.63],[.98,.16,.32,.51,side*.49],[1.43,.10,.31,.39,side*.35]]
	for i in range(sections.size()-1):
		var a: Array = sections[i].duplicate()
		var b: Array = sections[i+1].duplicate()
		a[0] += .006
		b[0] -= .006
		panel(pod,[a,b],RED)
	connector_beam(pod,"ExposedUndercutFrame",Vector3(side*.83,.31,-.48),Vector3(side*.64,.31,1.05),BLACK)
	connector_beam(pod,"RearDiagonal",Vector3(side*.63,.33,.83),Vector3(side*.34,.59,1.48),BLACK)
	box(pod,Vector3(side*(outer-.21),.66,-.556),Vector3(.34,.16,.025),BLACK)
	for i in range(5):
		box(pod,Vector3(side*(outer-.35+i*.07),.66,-.575),Vector3(.012,.14,.02),Color("424950"))
	for i in range(5):
		var slot := box(pod,Vector3(side*(.67-i*.032),.733-i*.038,.12+i*.13),Vector3(.21,.012,.027),BLACK)
		slot.rotation.y = side*.25
	for at: Vector3 in [Vector3(outer,.57,-.24),Vector3(.83,.46,.54),Vector3(.56,.37,1.04)]:
		axle_pin(pod,Vector3(side*at.x,at.y,at.z),Vector3(side,0,0),BLACK)
	label(pod,identity.prototype_name,Vector3(side*(outer+.035),.57,-.05),Vector3(0,side*PI/2,0),.0011)
	if identity.prototype_name.begins_with("C19"):
		panel(pod,[[-.52,.022,.53,.78,side*outer],[-.29,.022,.46,.77,side*outer]],GOLD)

func _engine_cover() -> void:
	var sections: Array = [[.60,.29,.43,1.17,0],[.82,.28,.42,1.14,0],[1.10,.23,.40,.99,0],[1.42,.17,.36,.77,0],[1.76,.10,.32,.52,0],[1.98,.075,.31,.40,0]]
	for i in range(sections.size()-1):
		var a: Array = sections[i].duplicate()
		var b: Array = sections[i+1].duplicate()
		a[0] += .005
		b[0] -= .005
		panel(exterior,[a,b],RED)
	box(exterior,Vector3(0,1.15,.70),Vector3(.27,.14,.23),BLACK)
	for side: float in [-1.0,1.0]:
		connector_beam(exterior,"GearboxFrame",Vector3(side*.35,.34,1.20),Vector3(side*.30,.43,1.94),BLACK)
		link(exterior,Vector3(side*.22,.42,1.80),Vector3(side*.30,.66,1.29),.04,Color("5c6268"))
		for i in range(7):
			var torus := TorusMesh.new()
			torus.inner_radius = .041
			torus.outer_radius = .055
			torus.rings = 12
			torus.ring_segments = 6
			var spring := mesh_node(exterior,torus,mat(GOLD),Vector3(side*.25,.49+i*.02,1.65-i*.045))
			spring.quaternion = Quaternion(Vector3.UP,Vector3(side*.08,.24,-.51).normalized())

func _wing(front: bool) -> void:
	var wing := Node3D.new()
	wing.name = "FrontWing" if front else "RearWing"
	add_child(wing)
	var z := -2.65 if front else 2.30
	var height := .25 if front else 1.0
	var span := 1.26 if front else .98
	for i in range(3 if front else 2):
		var blade := box(wing,Vector3(0,height+i*(.055 if front else .16),z+i*.14),Vector3(span*2,.032,.23 if front else .36),BLACK if i==0 else RED)
		blade.rotation.x = -.08
	for side: float in [-1.0,1.0]:
		connector_beam(wing,"WingEndplateHoles",Vector3(side*span,height+.1,z-.18),Vector3(side*span,height+.1,z+.48),BLACK)
		panel(wing,[[z-.22,.036,height-.05,height+.29,side*span],[z+.47,.036,height+.015,height+.31,side*span]],BLACK if front else RED)
		for offset: float in [0,.25]:
			axle_pin(wing,Vector3(side*(span+.045),height+.13,z+offset),Vector3(side,0,0),GOLD)
		if not front:
			connector_beam(wing,"RearWingPylon",Vector3(side*.24,.4,1.96),Vector3(side*.24,1.01,2.28),BLACK)
			box(wing,Vector3(side*.65,1.27,2.46),Vector3(.4,.025,.18),GOLD)
	if not front: label(wing,identity.prototype_name,Vector3(0,1.22,2.63),Vector3.ZERO,.0016)




func _ready() -> void:
	super._ready()
	# Stretch the structure, never the tire meshes or the driver's anatomy.
	exterior.scale.z = identity.length_scale
	for wing_name: String in ["FrontWing","RearWing"]:
		get_node(wing_name).scale.z = identity.length_scale
	for child in get_children():
		if child.name.begins_with("FrontWheel") or child.name.begins_with("RearWheel"):
			child.position.x = signf(child.position.x)*.87/.82
			child.position.z = (1.35 if child.name.begins_with("RearWheel") else -1.45)*identity.length_scale/.85
